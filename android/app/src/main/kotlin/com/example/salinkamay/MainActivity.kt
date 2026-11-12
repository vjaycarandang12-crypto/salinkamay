package com.example.salinkamay

import android.Manifest
import android.content.pm.PackageManager
import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Outline
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.ViewOutlineProvider
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.ImageButton
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.view.Surface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

private const val CONFIDENCE_THRESHOLD = 0.80f
private const val CLIP_FRAMES = 200

class MainActivity : FlutterActivity() {
    private var detector: HandLandmarkDetector? = null
    private var signClassifier: SignClassifier? = null
    private val CAMERA_PERMISSION_REQUEST_CODE = 100
    private lateinit var cameraExecutor: ExecutorService
    private lateinit var viewFinder: PreviewView
    private lateinit var cameraContainer: FrameLayout
    private var textureEntry: TextureRegistry.SurfaceTextureEntry? = null
    private var cameraProvider: ProcessCameraProvider? = null
    private var camera: androidx.camera.core.Camera? = null
    private var cameraSelector = CameraSelector.DEFAULT_FRONT_CAMERA
    
    private lateinit var labelInput: EditText
    private lateinit var recordButton: View
    private lateinit var statusBadge: LinearLayout
    private lateinit var statusDot: View
    private lateinit var statusText: TextView
    private lateinit var cameraButtonsContainer: LinearLayout
    private lateinit var flashButton: ImageButton
    private lateinit var timerButton: TextView
    private lateinit var clipButton: TextView
    private lateinit var skeletonButton: ImageButton
    private lateinit var powerButton: ImageButton
    private lateinit var handOverlay: HandOverlayView
    private lateinit var timerText: TextView
    private lateinit var countdownText: TextView

    private var selectedTimerSeconds = 0
    private var isCountingDown = false
    private val countdownHandler = Handler(Looper.getMainLooper())
    private var countdownRunnable: Runnable? = null

    private val recordedFrames = mutableListOf<List<Float>>()
    private var isRecording = false
    private var isClipMode = false
    private var isFlashOn = false
    private var isSkeletonVisible = true
    private var isCameraEnabled = true
    private var currentMode = "record"

    private var startTime = 0L
    private val timerHandler = Handler(Looper.getMainLooper())
    private val timerRunnable = object : Runnable {
        override fun run() {
            if (!isRecording) return
            val millis = System.currentTimeMillis() - startTime
            val seconds = (millis / 1000).toInt()
            val minutes = seconds / 60
            val remainingSeconds = seconds % 60
            val remainingMillis = millis % 1000
            
            timerText.text = String.format(Locale.getDefault(), "%02d:%02d.%03d", minutes, remainingSeconds, remainingMillis)
            timerHandler.postDelayed(this, 10)
        }
    }

    private val CHANNEL = "com.example.salinkamay/camera"
    private val PREDICTION_CHANNEL = "com.example.salinkamay/sign_predictions"
    private var predictionSink: EventChannel.EventSink? = null
    private var lastImageWidth = 0
    private var lastImageHeight = 0
    private var lastRotationDegrees = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setupCameraContainer()
        signClassifier = SignClassifier(this)
        detector = HandLandmarkDetector(this) { result ->
            val landmarks = result.landmarks()
            val handednesses = result.handednesses()
            val handDetected = landmarks.isNotEmpty()
            runOnUiThread {
                val handData = mutableListOf<Pair<List<Pair<Float, Float>>, String>>()
                for (i in landmarks.indices) {
                    val points = landmarks[i].map { Pair(it.x(), it.y()) }
                    val label = if (handednesses[i][0].categoryName() == "Left") "L" else "R"
                    handData.add(Pair(points, label))
                }
                handOverlay.updateData(handData, lastImageWidth, lastImageHeight, lastRotationDegrees)
                if (currentMode == "translate") updateStatusBadge(handDetected)
            }
            if (isRecording && handDetected) {
                if (isClipMode && recordedFrames.size >= CLIP_FRAMES) {
                    // Clip mode reached target frames limit
                } else {
                    val frameData = FloatArray(84) { 0f }
                    for (i in landmarks.indices) {
                        val hand = landmarks[i]
                        val handedness = handednesses[i][0]
                        val offset = if (handedness.categoryName() == "Left") 0 else 42
                        for (j in hand.indices) {
                            val landmark = hand[j]
                            frameData[offset + (j * 2)] = landmark.x()
                            frameData[offset + (j * 2) + 1] = landmark.y()
                        }
                    }
                    recordedFrames.add(frameData.toList())
                    if (isClipMode && recordedFrames.size >= CLIP_FRAMES) {
                        runOnUiThread {
                            if (isRecording) {
                                stopActualRecording()
                            }
                        }
                    }
                }
            }
            if (currentMode == "translate") {
                val handPointsList = mutableListOf<List<Map<String, Float>>>()
                for (i in landmarks.indices) {
                    val handPoints = landmarks[i].map { landmark ->
                        var rx = landmark.x()
                        var ry = landmark.y()
                        when (lastRotationDegrees) {
                            90 -> { rx = 1.0f - landmark.y(); ry = landmark.x() }
                            270 -> { rx = landmark.y(); ry = 1.0f - landmark.x() }
                            180 -> { rx = 1.0f - landmark.x(); ry = 1.0f - landmark.y() }
                        }
                        val finalX = if (cameraSelector == CameraSelector.DEFAULT_FRONT_CAMERA) (1.0f - rx) else rx
                        mapOf("x" to finalX, "y" to ry)
                    }
                    handPointsList.add(handPoints)
                }

                if (handDetected) {
                    try {
                        val frameData = FloatArray(84) { 0f }
                        for (i in landmarks.indices) {
                            val hand = landmarks[i]
                            val handednessList = handednesses.getOrNull(i)
                            val handedness = handednessList?.getOrNull(0)
                            val offset = if (handedness?.categoryName() == "Left") 0 else 42
                            for (j in hand.indices) {
                                if (j < 21) {
                                    val landmark = hand[j]
                                    frameData[offset + (j * 2)] = landmark.x()
                                    frameData[offset + (j * 2) + 1] = landmark.y()
                                }
                            }
                        }
                        signClassifier?.classify(frameData)?.let { (letter, confidence) ->
                            runOnUiThread {
                                if (confidence >= CONFIDENCE_THRESHOLD) {
                                    Log.d("MainActivity", "Predicted: $letter ($confidence)")
                                    predictionSink?.success(mapOf("letter" to letter, "confidence" to confidence, "detected" to true, "landmarks" to handPointsList))
                                } else {
                                    predictionSink?.success(mapOf("letter" to "-", "confidence" to null, "detected" to true, "landmarks" to handPointsList))
                                }
                            }
                        }
                    } catch (e: Exception) {
                        Log.e("MainActivity", "Error during classification", e)
                    }
                } else {
                    runOnUiThread {
                        predictionSink?.success(mapOf("letter" to "-", "confidence" to null, "detected" to false, "landmarks" to emptyList<List<Map<String, Float>>>()))
                    }
                }
            }
        }
        cameraExecutor = Executors.newSingleThreadExecutor()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, PREDICTION_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    predictionSink = events
                }

                override fun onCancel(arguments: Any?) {
                    predictionSink = null
                }
            }
        )

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "showCamera" -> {
                    val mode = call.argument<String>("mode") ?: "record"
                    val topOffset = call.argument<Double>("topOffset") ?: 0.0
                    val leftOffset = call.argument<Double>("leftOffset") ?: 0.0
                    val cardWidth = call.argument<Double>("cardWidth") ?: 0.0
                    val cardHeight = call.argument<Double>("cardHeight") ?: 0.0
                    
                    updateCameraPosition(topOffset, leftOffset, cardWidth, cardHeight)
                    setCameraMode(mode)
                    
                    if (allPermissionsGranted()) {
                        if (mode == "translate") {
                            if (textureEntry == null) {
                                textureEntry = flutterEngine.renderer.createSurfaceTexture()
                            }
                            startCamera(useTexture = true)
                            runOnUiThread {
                                cameraContainer.visibility = View.GONE
                            }
                            result.success(textureEntry?.id())
                        } else {
                            startCamera(useTexture = false)
                            runOnUiThread {
                                if (cameraContainer.parent == null) {
                                    addContentView(cameraContainer, cameraContainer.layoutParams)
                                }
                                cameraContainer.visibility = View.VISIBLE
                                cameraContainer.bringToFront()
                            }
                            result.success(null)
                        }
                    } else {
                        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), CAMERA_PERMISSION_REQUEST_CODE)
                        result.error("PERMISSION_DENIED", "Camera permission not granted", null)
                    }
                }
                "hideCamera" -> {
                    stopCamera()
                    cameraContainer.visibility = View.GONE
                    result.success(null)
                }
                "toggleFlash" -> {
                    val enable = call.argument<Boolean>("enable") ?: false
                    updateFlash(enable)
                    result.success(null)
                }
                "flipCamera" -> {
                    flipCamera()
                    result.success(null)
                }
                "toggleSkeleton" -> {
                    toggleSkeleton()
                    result.success(null)
                }
                "toggleCameraActiveState" -> {
                    toggleCameraActiveState()
                    result.success(null)
                }
                "updateLabel" -> {
                    val label = call.argument<String>("label") ?: "UNLABELED"
                    runOnUiThread {
                        if (::labelInput.isInitialized) {
                            labelInput.setText(label)
                        }
                    }
                    result.success(null)
                }
                "setTimer" -> {
                    val seconds = call.argument<Int>("seconds") ?: 0
                    updateTimerSeconds(seconds)
                    result.success(null)
                }
                "getTimer" -> {
                    result.success(selectedTimerSeconds)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun updateCameraPosition(topOffset: Double, leftOffset: Double, widthDp: Double, heightDp: Double) {
        val density = resources.displayMetrics.density
        val topMarginPx = (topOffset * density).toInt()
        val leftMarginPx = (leftOffset * density).toInt()
        val widthPx = if (widthDp > 0) (widthDp * density).toInt() else ViewGroup.LayoutParams.MATCH_PARENT
        val heightPx = if (heightDp > 0) (heightDp * density).toInt() else ViewGroup.LayoutParams.MATCH_PARENT
        
        runOnUiThread {
            if (::cameraContainer.isInitialized) {
                val params = cameraContainer.layoutParams as FrameLayout.LayoutParams
                params.topMargin = topMarginPx
                params.leftMargin = leftMarginPx
                params.width = widthPx
                params.height = heightPx
                params.gravity = Gravity.TOP or Gravity.START
                cameraContainer.layoutParams = params
                cameraContainer.requestLayout()
            }
        }
    }

    private fun setCameraMode(mode: String) {
        currentMode = mode
        runOnUiThread {
            if (::labelInput.isInitialized && ::recordButton.isInitialized && ::statusBadge.isInitialized && 
                ::cameraButtonsContainer.isInitialized && ::timerText.isInitialized) {
                if (mode == "record") {
                    labelInput.visibility = View.VISIBLE
                    recordButton.visibility = View.VISIBLE
                    timerText.visibility = View.GONE
                    statusBadge.visibility = View.GONE
                    cameraButtonsContainer.visibility = View.VISIBLE
                    
                    // In record mode, show Flash, Timer, and CLIP
                    if (::timerButton.isInitialized) timerButton.visibility = View.VISIBLE
                    if (::clipButton.isInitialized) clipButton.visibility = View.VISIBLE
                    skeletonButton.visibility = View.GONE
                    powerButton.visibility = View.GONE
                    
                    // Position buttons below the AppBar (approx 60dp)
                    val buttonMarginTop = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 60f, resources.displayMetrics).toInt()
                    val sideMarginPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 14f, resources.displayMetrics).toInt()
                    val btnParams = cameraButtonsContainer.layoutParams as FrameLayout.LayoutParams
                    btnParams.setMargins(0, buttonMarginTop, sideMarginPx, 0)
                    cameraButtonsContainer.layoutParams = btnParams

                    // Push label input lower to avoid overlapping with buttons
                    val labelMarginTop = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 230f, resources.displayMetrics).toInt()
                    val labelParams = labelInput.layoutParams as FrameLayout.LayoutParams
                    labelParams.topMargin = labelMarginTop
                    labelInput.layoutParams = labelParams
                } else {
                    labelInput.visibility = View.GONE
                    recordButton.visibility = View.GONE
                    timerText.visibility = View.GONE
                    statusBadge.visibility = View.VISIBLE
                    cameraButtonsContainer.visibility = View.VISIBLE
                    
                    if (::timerButton.isInitialized) timerButton.visibility = View.GONE
                    if (::clipButton.isInitialized) clipButton.visibility = View.GONE
                    skeletonButton.visibility = View.VISIBLE
                    powerButton.visibility = View.VISIBLE
                    
                    // Reset margins for translate mode (12dp from edges)
                    val marginPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 12f, resources.displayMetrics).toInt()
                    val btnParams = cameraButtonsContainer.layoutParams as FrameLayout.LayoutParams
                    btnParams.setMargins(0, marginPx, marginPx, 0)
                    cameraButtonsContainer.layoutParams = btnParams

                    updateStatusBadge(false)
                }
            }
        }
    }

    private fun setupCameraContainer() {
        cameraContainer = FrameLayout(this).apply {
            layoutParams = FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
            background = GradientDrawable().apply {
                setColor(Color.TRANSPARENT)
            }
            elevation = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 4f, resources.displayMetrics)
            outlineProvider = object : ViewOutlineProvider() {
                override fun getOutline(view: View, outline: Outline) {
                    outline.setRoundRect(0, 0, view.width, view.height, TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 20f, resources.displayMetrics))
                }
            }
            clipToOutline = true
            visibility = View.GONE
        }

        viewFinder = PreviewView(this).apply {
            layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
            scaleType = PreviewView.ScaleType.FILL_CENTER
        }
        cameraContainer.addView(viewFinder)

        handOverlay = HandOverlayView(this).apply {
            layoutParams = ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        }
        cameraContainer.addView(handOverlay)

        setupRecordingUI()
        setupTranslationUI()
    }

    private fun setupRecordingUI() {
        val paddingPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 16f, resources.displayMetrics).toInt()
        val labelTopMarginPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 100f, resources.displayMetrics).toInt()
        labelInput = EditText(this).apply {
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.TOP; setMargins(paddingPx, labelTopMarginPx, paddingPx, 0)
            }
            hint = "Enter Sign Label"; setHintTextColor(0xAAFFFFFF.toInt()); setTextColor(Color.WHITE)
            setBackgroundColor(0x66000000); setPadding(30, 30, 30, 30); setSingleLine(true); visibility = View.GONE
            isEnabled = true
        }
        cameraContainer.addView(labelInput)
        
        // Resize record button: make it bigger (e.g., 96dp instead of 72dp)
        val buttonSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 96f, resources.displayMetrics).toInt()
        recordButton = View(this).apply {
            layoutParams = FrameLayout.LayoutParams(buttonSize, buttonSize).apply {
                gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL; bottomMargin = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 24f, resources.displayMetrics).toInt()
            }
            visibility = View.GONE; setOnClickListener { toggleRecording() }
        }
        updateRecordButtonUI(); cameraContainer.addView(recordButton)

        timerText = TextView(this).apply {
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
                bottomMargin = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 130f, resources.displayMetrics).toInt()
            }
            text = "00:00.000"
            setTextColor(Color.WHITE)
            textSize = 24f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            visibility = View.GONE
        }
        cameraContainer.addView(timerText)

        countdownText = TextView(this).apply {
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.CENTER
            }
            setTextColor(Color.WHITE)
            textSize = 100f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setShadowLayer(20f, 0f, 4f, Color.BLACK)
            visibility = View.GONE
        }
        cameraContainer.addView(countdownText)
    }

    private fun setupTranslationUI() {
        val marginPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 12f, resources.displayMetrics).toInt()
        val buttonSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 44f, resources.displayMetrics).toInt()
        val buttonPadding = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 10f, resources.displayMetrics).toInt()

        statusBadge = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.TOP or Gravity.START; setMargins(marginPx, marginPx, 0, 0)
            }
            setPadding(24, 16, 24, 16)
            background = GradientDrawable().apply { setColor(0xFF2B6BFF.toInt()); cornerRadius = 40f }
            visibility = View.GONE
        }
        statusDot = View(this).apply {
            layoutParams = LinearLayout.LayoutParams(16, 16).apply { setMargins(0, 0, 16, 0) }
            background = GradientDrawable().apply { shape = GradientDrawable.OVAL; setColor(Color.RED) }
        }
        statusBadge.addView(statusDot)
        statusText = TextView(this).apply {
            text = "No Hand detected"; setTextColor(Color.WHITE); textSize = 12f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        statusBadge.addView(statusText); cameraContainer.addView(statusBadge)

        // Native camera control buttons
        cameraButtonsContainer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.TOP or Gravity.END; setMargins(0, marginPx, marginPx, 0)
            }
            visibility = View.GONE
        }
        
        flashButton = ImageButton(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = marginPx }
            scaleType = ImageView.ScaleType.CENTER_INSIDE
            setPadding(buttonPadding, buttonPadding, buttonPadding, buttonPadding)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(0x66000000)
            }
            val resId = resources.getIdentifier("ic_flash", "drawable", packageName)
            if (resId != 0) setImageResource(resId)
            setOnClickListener { toggleFlash() }
        }

        timerButton = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = marginPx }
            gravity = Gravity.CENTER
            textSize = 11f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setTextColor(Color.WHITE)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(0x66000000)
            }
            text = "OFF"
            setOnClickListener { cycleTimerOption() }
            visibility = View.GONE
        }

        clipButton = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = marginPx }
            gravity = Gravity.CENTER
            textSize = 11f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setTextColor(Color.WHITE)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(if (isClipMode) 0xFF2B6BFF.toInt() else 0x66000000)
            }
            text = "CLIP"
            setOnClickListener { toggleClipMode() }
            visibility = View.GONE
        }

        skeletonButton = ImageButton(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { topMargin = marginPx }
            scaleType = ImageView.ScaleType.CENTER_INSIDE
            setPadding(buttonPadding, buttonPadding, buttonPadding, buttonPadding)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(if (isSkeletonVisible) 0xFF2B6BFF.toInt() else 0x66000000)
            }
            val resId = resources.getIdentifier(if (isSkeletonVisible) "ic_eye_open" else "ic_eye_closed", "drawable", packageName)
            if (resId != 0) setImageResource(resId)
            setOnClickListener { toggleSkeleton() }
        }

        powerButton = ImageButton(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { topMargin = marginPx }
            scaleType = ImageView.ScaleType.CENTER_INSIDE
            setPadding(buttonPadding, buttonPadding, buttonPadding, buttonPadding)
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(0xFF2B6BFF.toInt())
            }
            val resId = resources.getIdentifier("ic_power", "drawable", packageName)
            if (resId != 0) setImageResource(resId)
            setOnClickListener { toggleCameraActiveState() }
        }
        
        cameraButtonsContainer.addView(flashButton)
        cameraButtonsContainer.addView(timerButton)
        cameraButtonsContainer.addView(clipButton)
        cameraButtonsContainer.addView(skeletonButton)
        cameraButtonsContainer.addView(powerButton)
        cameraContainer.addView(cameraButtonsContainer)
    }

    private fun toggleClipMode() {
        isClipMode = !isClipMode
        runOnUiThread {
            if (::clipButton.isInitialized) {
                clipButton.background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(if (isClipMode) 0xFF2B6BFF.toInt() else 0x66000000)
                }
            }
        }
        val status = if (isClipMode) "ON" else "OFF"
        Toast.makeText(this, "Clip Mode: $status", Toast.LENGTH_SHORT).show()
    }

    private fun toggleFlash() {
        updateFlash(!isFlashOn)
    }

    private fun updateFlash(enable: Boolean) {
        isFlashOn = enable
        try {
            camera?.cameraControl?.enableTorch(isFlashOn)
        } catch (e: Exception) {
            Log.e("MainActivity", "Error setting torch: ${e.message}")
        }
        runOnUiThread {
            if (::flashButton.isInitialized) {
                flashButton.background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(if (isFlashOn) 0xFF2B6BFF.toInt() else 0x66000000)
                }
            }
        }
    }

    private fun flipCamera() {
        cameraSelector = if (cameraSelector == CameraSelector.DEFAULT_FRONT_CAMERA) {
            CameraSelector.DEFAULT_BACK_CAMERA
        } else {
            CameraSelector.DEFAULT_FRONT_CAMERA
        }
        handOverlay.isFrontCamera = (cameraSelector == CameraSelector.DEFAULT_FRONT_CAMERA)
        startCamera(useTexture = (currentMode == "translate"))
    }

    private fun toggleSkeleton() {
        isSkeletonVisible = !isSkeletonVisible
        handOverlay.isSkeletonVisible = isSkeletonVisible
        runOnUiThread {
            if (::skeletonButton.isInitialized) {
                skeletonButton.background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(if (isSkeletonVisible) 0xFF2B6BFF.toInt() else 0x66000000)
                }
                val resId = resources.getIdentifier(if (isSkeletonVisible) "ic_eye_open" else "ic_eye_closed", "drawable", packageName)
                if (resId != 0) skeletonButton.setImageResource(resId)
            }
        }
        val status = if (isSkeletonVisible) "ON" else "OFF"
        Toast.makeText(this, "Skeleton Landmarks: $status", Toast.LENGTH_SHORT).show()
    }

    private fun toggleCameraActiveState() {
        isCameraEnabled = !isCameraEnabled
        runOnUiThread {
            if (isCameraEnabled) {
                startCamera(useTexture = (currentMode == "translate"))
                if (currentMode != "translate") {
                    viewFinder.visibility = View.VISIBLE
                    handOverlay.visibility = View.VISIBLE
                    statusBadge.visibility = View.VISIBLE
                }
                if (::flashButton.isInitialized) {
                    flashButton.alpha = 1.0f; skeletonButton.alpha = 1.0f
                    flashButton.isEnabled = true; skeletonButton.isEnabled = true
                    powerButton.background = GradientDrawable().apply {
                        shape = GradientDrawable.OVAL
                        setColor(0xFF2B6BFF.toInt())
                    }
                }
            } else {
                stopCamera()
                if (currentMode != "translate") {
                    viewFinder.visibility = View.INVISIBLE
                    handOverlay.visibility = View.INVISIBLE
                    statusBadge.visibility = View.GONE
                }
                if (::flashButton.isInitialized) {
                    flashButton.alpha = 0.5f; skeletonButton.alpha = 0.5f
                    flashButton.isEnabled = false; skeletonButton.isEnabled = false
                    powerButton.background = GradientDrawable().apply {
                        shape = GradientDrawable.OVAL
                        setColor(0x66000000)
                    }
                }
            }
        }
        val status = if (isCameraEnabled) "ON" else "OFF"
        Toast.makeText(this, "Camera: $status", Toast.LENGTH_SHORT).show()
    }

    private fun updateStatusBadge(detected: Boolean) {
        if (::statusText.isInitialized && ::statusDot.isInitialized) {
            statusText.text = if (detected) "Hand detected" else "No Hand detected"
            (statusDot.background as GradientDrawable).setColor(if (detected) Color.GREEN else Color.RED)
        }
    }

    private fun cycleTimerOption() {
        val nextSeconds = when (selectedTimerSeconds) {
            0 -> 3
            3 -> 5
            5 -> 10
            else -> 0
        }
        updateTimerSeconds(nextSeconds)
    }

    private fun updateTimerSeconds(seconds: Int) {
        selectedTimerSeconds = seconds
        runOnUiThread {
            if (::timerButton.isInitialized) {
                val label = if (seconds == 0) "OFF" else "${seconds}s"
                timerButton.text = label
                timerButton.background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(if (seconds > 0) 0xFF2B6BFF.toInt() else 0x66000000)
                }
            }
        }
        val toastMsg = if (seconds == 0) "Timer: OFF" else "Timer: ${seconds}s"
        Toast.makeText(this, toastMsg, Toast.LENGTH_SHORT).show()
    }

    private fun toggleRecording() {
        if (isRecording) {
            stopActualRecording()
        } else if (isCountingDown) {
            cancelCountdown()
        } else {
            if (selectedTimerSeconds > 0) {
                startCountdown(selectedTimerSeconds)
            } else {
                startActualRecording()
            }
        }
    }

    private fun startCountdown(seconds: Int) {
        isCountingDown = true
        var remaining = seconds
        runOnUiThread {
            if (::countdownText.isInitialized) {
                countdownText.text = remaining.toString()
                countdownText.visibility = View.VISIBLE
            }
        }

        countdownRunnable = object : Runnable {
            override fun run() {
                remaining--
                if (remaining > 0) {
                    runOnUiThread {
                        if (::countdownText.isInitialized) {
                            countdownText.text = remaining.toString()
                        }
                    }
                    countdownHandler.postDelayed(this, 1000)
                } else {
                    cancelCountdown()
                    runOnUiThread {
                        startActualRecording()
                    }
                }
            }
        }
        countdownHandler.postDelayed(countdownRunnable!!, 1000)
    }

    private fun cancelCountdown() {
        countdownRunnable?.let { countdownHandler.removeCallbacks(it) }
        countdownRunnable = null
        isCountingDown = false
        runOnUiThread {
            if (::countdownText.isInitialized) {
                countdownText.visibility = View.GONE
            }
        }
    }

    private fun startActualRecording() {
        isRecording = true
        recordedFrames.clear()
        timerText.text = "00:00.000"
        timerText.visibility = View.VISIBLE
        startTime = System.currentTimeMillis()
        timerHandler.post(timerRunnable)
        updateRecordButtonUI()
    }

    private fun stopActualRecording() {
        isRecording = false
        timerText.visibility = View.GONE
        timerHandler.removeCallbacks(timerRunnable)
        saveRecordedData()
        updateRecordButtonUI()
    }

    private fun saveRecordedData() {
        if (recordedFrames.isEmpty()) return
        val label = labelInput.text.toString().trim().ifEmpty { "UNLABELED" }
        try {
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
            val fileName = if (isClipMode) "${label}_clip_$timestamp.csv" else "${label}_$timestamp.csv"
            val file = File(getExternalFilesDir(null), fileName)
            FileOutputStream(file).use { output ->
                recordedFrames.forEach { frame -> output.write((frame.joinToString(",") + "\n").toByteArray()) }
            }
            Toast.makeText(this, "Saved: $label (${recordedFrames.size} frames)", Toast.LENGTH_SHORT).show()
        } catch (e: Exception) { Log.e("MainActivity", "Failed to save CSV", e) } finally { recordedFrames.clear() }
    }

    private fun updateRecordButtonUI() {
        if (!::recordButton.isInitialized) return
        recordButton.background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            if (isRecording) setColor(0xFFFF0000.toInt()) 
            else { setColor(0x00000000); setStroke(TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 4f, resources.displayMetrics).toInt(), 0xFFFF0000.toInt()) }
        }
    }

    private fun allPermissionsGranted() = ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == CAMERA_PERMISSION_REQUEST_CODE) {
            if (allPermissionsGranted()) { startCamera(); cameraContainer.visibility = View.VISIBLE; cameraContainer.bringToFront() }
        }
    }

    private fun startCamera(useTexture: Boolean = false) {
        val cameraProviderFuture = ProcessCameraProvider.getInstance(this)
        cameraProviderFuture.addListener({
            try {
                cameraProvider = cameraProviderFuture.get()
                val preview = Preview.Builder().build().also { p ->
                    if (useTexture && textureEntry != null) {
                        p.setSurfaceProvider { request ->
                            val resolution = request.resolution
                            val texture = textureEntry?.surfaceTexture()
                            texture?.setDefaultBufferSize(resolution.width, resolution.height)
                            val surface = Surface(texture)
                            request.provideSurface(surface, ContextCompat.getMainExecutor(this)) {
                                surface.release()
                            }
                        }
                    } else {
                        p.setSurfaceProvider(viewFinder.surfaceProvider)
                    }
                }
                val imageAnalysis = ImageAnalysis.Builder().setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST).setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888).build()
                imageAnalysis.setAnalyzer(cameraExecutor) { imageProxy -> processImageProxy(imageProxy) }
                cameraProvider?.unbindAll()
                camera = cameraProvider?.bindToLifecycle(this, cameraSelector, preview, imageAnalysis)
            } catch (exc: Exception) { Log.e("MainActivity", "Use case binding failed", exc) }
        }, ContextCompat.getMainExecutor(this))
    }

    private fun stopCamera() {
        cancelCountdown()
        cameraProvider?.unbindAll()
    }

    private fun processImageProxy(imageProxy: ImageProxy) {
        lastImageWidth = imageProxy.width; lastImageHeight = imageProxy.height
        val newRotation = imageProxy.imageInfo.rotationDegrees
        if (newRotation != lastRotationDegrees) { lastRotationDegrees = newRotation; Log.d("MainActivity", "Rotation: $lastRotationDegrees") }
        detector?.detectLiveStream(imageProxy.toBitmap(), System.currentTimeMillis())
        imageProxy.close()
    }

    override fun onDestroy() {
        super.onDestroy()
        cameraExecutor.shutdown()
        detector?.close()
        signClassifier?.close()
    }

    class HandOverlayView(context: Context) : View(context) {
        private var handData: List<Pair<List<Pair<Float, Float>>, String>> = emptyList()
        private var imageWidth = 0; private var imageHeight = 0; private var rotationDegrees = 0
        var isFrontCamera = true
        var isSkeletonVisible = true
        private val dotPaint = Paint().apply { color = Color.CYAN; style = Paint.Style.FILL; isAntiAlias = true }
        private val linePaint = Paint().apply { color = Color.WHITE; style = Paint.Style.STROKE; strokeWidth = 4f; isAntiAlias = true }
        private val textPaint = Paint().apply { color = Color.YELLOW; textSize = 48f; isAntiAlias = true; textAlign = Paint.Align.CENTER; typeface = Typeface.DEFAULT_BOLD }
        private val connections = listOf(
            Pair(0, 1), Pair(1, 2), Pair(2, 3), Pair(3, 4), // Thumb
            Pair(0, 5), Pair(5, 6), Pair(6, 7), Pair(7, 8), // Index
            Pair(0, 9), Pair(9, 10), Pair(10, 11), Pair(11, 12), // Middle
            Pair(0, 13), Pair(13, 14), Pair(14, 15), Pair(15, 16), // Ring
            Pair(0, 17), Pair(17, 18), Pair(18, 19), Pair(19, 20), // Pinky
            Pair(5, 9), Pair(9, 13), Pair(13, 17) // Palm
        )
        fun updateData(newData: List<Pair<List<Pair<Float, Float>>, String>>, imgWidth: Int, imgHeight: Int, rotation: Int) { handData = newData; imageWidth = imgWidth; imageHeight = imgHeight; rotationDegrees = rotation; invalidate() }
        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            if (!isSkeletonVisible || imageWidth == 0 || imageHeight == 0) return
            val scale = Math.max(width.toFloat() / (if (rotationDegrees % 180 != 0) imageHeight else imageWidth), height.toFloat() / (if (rotationDegrees % 180 != 0) imageWidth else imageHeight))
            val sW = (if (rotationDegrees % 180 != 0) imageHeight else imageWidth) * scale
            val sH = (if (rotationDegrees % 180 != 0) imageWidth else imageHeight) * scale
            val oX = (width - sW) / 2f; val oY = (height - sH) / 2f
            for (hand in handData) {
                val pixelPoints = hand.first.map { p ->
                    var rx = p.first; var ry = p.second
                    when (rotationDegrees) {
                        90 -> { rx = 1.0f - p.second; ry = p.first }
                        270 -> { rx = p.second; ry = 1.0f - p.first }
                        180 -> { rx = 1.0f - p.first; ry = 1.0f - p.second }
                    }
                    val finalX = if (isFrontCamera) (1.0f - rx) else rx
                    Pair(finalX * sW + oX, ry * sH + oY)
                }
                for (conn in connections) {
                    if (conn.first < pixelPoints.size && conn.second < pixelPoints.size) {
                        canvas.drawLine(pixelPoints[conn.first].first, pixelPoints[conn.first].second, pixelPoints[conn.second].first, pixelPoints[conn.second].second, linePaint)
                    }
                }
                for (point in pixelPoints) canvas.drawCircle(point.first, point.second, 8f, dotPaint)
                canvas.drawText(hand.second, pixelPoints[0].first, pixelPoints[0].second + 60f, textPaint)
            }
        }
    }
}
