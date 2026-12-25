package com.example.salinkamay

import android.Manifest
import android.content.pm.PackageManager
import android.content.Context
import android.graphics.BlurMaskFilter
import android.graphics.Canvas
import org.tensorflow.lite.Interpreter
import java.io.FileInputStream
import java.nio.MappedByteBuffer
import java.nio.channels.FileChannel
import android.graphics.Color
import android.graphics.Outline
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.ViewOutlineProvider
import android.view.WindowManager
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
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.components.containers.Category
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import android.net.Uri
import android.media.MediaPlayer
import android.view.TextureView
import android.graphics.SurfaceTexture
import androidx.activity.result.contract.ActivityResultContracts
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.ArrayDeque
import java.util.Date
import java.util.Locale
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

private const val CONFIDENCE_THRESHOLD = 0.80f
private const val CLIP_FRAMES = 200
private const val ROLLING_BUFFER_SIZE = 120
private const val RESAMPLED_FRAMES_COUNT = 60
private const val IDLE_FRAME_LIMIT = 10
private const val MIN_SEGMENT_FRAMES = 5
private const val MIN_CLIP_FRAMES = 9
private const val MIN_CLIP_TRAVEL = 0.05f  // low so small face/chest signs (e.g. MAMA, PULA) aren't rejected

// Motion vs Static Detection Constants
private const val STILL_THRESHOLD = 0.016f
private const val MOTION_START_SPEED = 0.032f
private const val PAUSE_GRACE_MS = 600L
private const val SETTLE_MS = 400L
private const val STILL_HOLD_MS = 250L
private const val PRE_MOTION_LETTERS = 15     // static letters kept from just before a motion starts

// Collector CLIP Recording Constants
private const val COLLECTOR_MAX_FRAMES = 60
private const val COLLECTOR_NO_HAND_LIMIT_MS = 300L
private const val COLLECTOR_STILL_LIMIT_MS = 600L
private const val COLLECTOR_COOLDOWN_MS = 800L
private const val COLLECTOR_MOTION_START_SPEED = 0.030f
private const val COLLECTOR_STILL_SPEED = 0.018f
private const val COLLECTOR_2H_MIN_BOTH_RATIO = 0.6f

// Clip face/body location features appended after the 88 hand features (see buildClipFrame)
private const val CLIP_FACE_FEATURES = 29
private const val CLIP_HEAD_FEATURES = 6      // nose x,y, yaw, pitch, roll, no-head flag
private const val CLIP_FRAME_SIZE = 88 + CLIP_FACE_FEATURES + CLIP_HEAD_FEATURES
private const val CHEST_BELOW_CHIN = 1.5f      // face heights
private const val SHOULDER_BELOW_CHIN = 0.6f   // face heights
private const val SHOULDER_SIDE = 1.3f         // face widths
private const val FACE_HOLD_MS = 1000L         // keep last face while a hand covers it

class MainActivity : FlutterActivity() {
    private var detectMode = "both" // "both", "static", or "motion"
    private var lastStaticLogTime = 0L

    // Collector state variables
    private val collectorFrames = mutableListOf<FloatArray>()
    private val collectorFrameTimes = mutableListOf<Long>()
    private var isCollectorCollecting = false
    private var collectorLastHandTime = 0L
    private var collectorStillStartTime = 0L
    private var collectorCooldownUntil = 0L
    private var collectorPrevHandFrame: FloatArray? = null

    private fun logStaticMode(label: String, conf: Float, sent: Boolean, reason: String = "OK") {
        val now = SystemClock.elapsedRealtime()
        if (now - lastStaticLogTime >= 1000L) {
            lastStaticLogTime = now
            Log.i("MainActivity", "STATIC mode: label=$label conf=${(conf * 100).toInt()}% sent=$sent reason=$reason")
        }
    }
    private var detector: HandLandmarkDetector? = null
    private var signClassifier: SignClassifier? = null
    private val segmentStaticLetters = mutableListOf<String>()
    private var lastMotionTime = 0L
    private var stillStartTime = 0L
    private var motionSegmentEndTime = 0L
    private var segmentStartTime = 0L
    private val recentMovements = ArrayDeque<Float>()
    private var faceExpressionHelper: FaceExpressionHelper? = null
    private var faceFrameCount = 0L
    private var lastGoodFace: List<Double> = emptyList()
    private var lastGoodFaceTime = 0L

    private var clipInterpreter: Interpreter? = null
    private var clipLabels: List<String> = emptyList()

    private val rollingBuffer = ArrayDeque<FloatArray>()
    private val rollingBuffer30 = ArrayDeque<FloatArray>()
    private val rollingBuffer30WristX = ArrayDeque<List<Float>>()
    private var lastHandSeenTime30 = 0L
    private var frameCounter30 = 0
    private val activeSegment = mutableListOf<FloatArray>()
    private var isSegmentCollecting = false
    private var idleFrameCounter = 0
    private var missedFrameCounter = 0
    private var prevHandFrame: FloatArray? = null
    var capturedSegment: List<FloatArray>? = null
        private set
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
    private lateinit var datasetButton: TextView
    private lateinit var flashButton: ImageButton
    private lateinit var timerButton: TextView
    private lateinit var clipButton: TextView
    private lateinit var twoHandsButton: TextView
    private lateinit var faceButton: TextView
    private lateinit var importButton: TextView
    private lateinit var skeletonButton: ImageButton
    private lateinit var powerButton: ImageButton
    private lateinit var handOverlay: HandOverlayView
    private lateinit var timerText: TextView

    private var isVideoImportActive = false
    private var importedSavedCount = 0
    private var mediaPlayer: MediaPlayer? = null
    private var videoTextureView: TextureView? = null
    private var videoFrameHandler: Handler? = null
    private var videoFrameRunnable: Runnable? = null
    private var videoUri: Uri? = null
    private val VIDEO_PICKER_REQUEST_CODE = 200
    private lateinit var countdownText: TextView
    private lateinit var recordHandChip: TextView
    private lateinit var savedClipToastContainer: LinearLayout
    private lateinit var savedClipToastTitleText: TextView
    private lateinit var savedClipToastSubtitleText: TextView
    private val savedClipToastHandler = Handler(Looper.getMainLooper())
    private var savedClipToastRunnable: Runnable? = null
    @Volatile private var lastSavedFiles: List<File> = emptyList()

    private var selectedTimerSeconds = 0
    private var isCountingDown = false
    private val countdownHandler = Handler(Looper.getMainLooper())
    private var countdownRunnable: Runnable? = null

    private val recordedFrames = mutableListOf<List<Float>>()
    private val faceFrames = mutableListOf<List<Float>>()
    private var isRecording = false
    private var isClipMode = true // Clip mode on by default in the Dataset Collector
    private var isTwoHandsMode = false
    private var isFaceMode = false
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
        initClipModel()
        signClassifier = SignClassifier(this)
        faceExpressionHelper = FaceExpressionHelper(this) { _ ->
            if (isRecording && isFaceMode) {
                val blendshapes = faceExpressionHelper?.currentBlendshapes
                if (blendshapes != null && blendshapes.size == 52) {
                    faceFrames.add(blendshapes.toList())
                }
            }
            runOnUiThread {
                val landmarks = faceExpressionHelper?.currentLandmarks ?: emptyList()
                val label = faceExpressionHelper?.currentLabel ?: "None"
                handOverlay.updateFaceData(landmarks, label, lastImageWidth, lastImageHeight, lastRotationDegrees)
            }
        }
        detector = HandLandmarkDetector(this) { result ->
            val landmarks = result.landmarks()
            val handednesses = result.handednesses()
            val handDetected = landmarks.isNotEmpty()

            val collectorClipEnabled = isClipMode && isRecording
            if (currentMode == "record" && collectorClipEnabled) {
                processCollectorClipRecording(handDetected, landmarks, handednesses)
                return@HandLandmarkDetector
            }

            val currentTime = System.currentTimeMillis()
            frameCounter30++

            if (handDetected) {
                lastHandSeenTime30 = currentTime
                val fullFrame = normalizeHandLandmarks(landmarks, handednesses)
                val frame84 = fullFrame.copyOfRange(0, 84)

                val wristXs = mutableListOf<Float>()
                if (fullFrame[84] != 0f || fullFrame[85] != 0f) {
                    wristXs.add(fullFrame[84])
                }
                if (fullFrame[86] != 0f || fullFrame[87] != 0f) {
                    wristXs.add(fullFrame[86])
                }

                rollingBuffer30.addLast(frame84)
                rollingBuffer30WristX.addLast(wristXs)
                if (rollingBuffer30.size > 30) {
                    rollingBuffer30.removeFirst()
                    rollingBuffer30WristX.removeFirst()
                }
            } else {
                if (lastHandSeenTime30 != 0L && currentTime - lastHandSeenTime30 < 500) {
                    rollingBuffer30.addLast(FloatArray(84))
                    rollingBuffer30WristX.addLast(emptyList())
                    if (rollingBuffer30.size > 30) {
                        rollingBuffer30.removeFirst()
                        rollingBuffer30WristX.removeFirst()
                    }
                } else {
                    rollingBuffer30.clear()
                    rollingBuffer30WristX.clear()
                }
            }

            if (frameCounter30 % 5 == 0 && rollingBuffer30.size == 30) {
                val allWristXs = rollingBuffer30WristX.flatten()
                val minWristX = allWristXs.minOrNull() ?: 0f
                val maxWristX = allWristXs.maxOrNull() ?: 0f
                Log.d("MainActivity", "buffer ready: wrist x range = $minWristX to $maxWristX")
            }

            runOnUiThread {
                val handData = mutableListOf<Pair<List<Pair<Float, Float>>, String>>()
                for (i in landmarks.indices) {
                    val points = landmarks[i].map { Pair(it.x(), it.y()) }
                    val label = if (handednesses[i][0].categoryName() == "Left") "L" else "R"
                    handData.add(Pair(points, label))
                }
                handOverlay.updateData(handData, lastImageWidth, lastImageHeight, lastRotationDegrees)
                if (currentMode == "translate") updateStatusBadge(handDetected)
                if (currentMode == "record") updateRecordHandChip(landmarks, handednesses)
            }
            if (currentMode == "record" && isRecording && handDetected) {
                val frameData = if (isClipMode) buildClipFrame(landmarks, handednesses) else normalizeHandLandmarks(landmarks, handednesses)
                recordedFrames.add(frameData.toList())

                if (!isClipMode) {
                    if (recordedFrames.size == 30) {
                        val batch = ArrayList(recordedFrames)
                        recordedFrames.clear()
                        saveStatic30FrameBatch(batch)
                    }
                } else {
                    runOnUiThread {
                        if (::recordHandChip.isInitialized) {
                            recordHandChip.text = "Recording: ${recordedFrames.size} frames"
                        }
                    }
                }

                if (isFaceMode) {
                    val blendshapes = faceExpressionHelper?.currentBlendshapes
                    if (blendshapes != null && blendshapes.size == 52) {
                        faceFrames.add(blendshapes.toList())
                    }
                }
            }

            if (isVideoImportActive && handDetected) {
                val label = getSanitizedLabel()
                if (label.isNotEmpty()) {
                    val frameData = if (isClipMode) buildClipFrame(landmarks, handednesses) else normalizeHandLandmarks(landmarks, handednesses)
                    if (!isClipMode) {
                        recordedFrames.add(frameData.toList())
                        importedSavedCount++
                        val count = importedSavedCount
                        runOnUiThread {
                            if (::recordHandChip.isInitialized) {
                                recordHandChip.text = "Saved: $count frames"
                            }
                        }
                        if (recordedFrames.size == 30) {
                            val batch = ArrayList(recordedFrames)
                            recordedFrames.clear()
                            saveStatic30FrameBatch(batch)
                        }
                    } else {
                        recordedFrames.add(frameData.toList())
                    }

                    if (isFaceMode) {
                        val blendshapes = faceExpressionHelper?.currentBlendshapes
                        if (blendshapes != null && blendshapes.size == 52) {
                            faceFrames.add(blendshapes.toList())
                        }
                    }
                }
            }

            val isSegmentDetectionActive = (currentMode == "translate" && detectMode != "static")
            var movementValue = 0f
            val now = SystemClock.elapsedRealtime()

            if (isSegmentDetectionActive) {
                val frameData = buildClipFrame(landmarks, handednesses)

                // 1. Maintain 120-frame rolling buffer ONLY when hand is detected
                if (handDetected) {
                    rollingBuffer.addLast(frameData)
                    if (rollingBuffer.size > ROLLING_BUFFER_SIZE) {
                        rollingBuffer.removeFirst()
                    }
                }

                // 2. Start/stop dynamic segment movement detection
                if (handDetected) {
                    missedFrameCounter = 0
                    val instantMovement = if (prevHandFrame != null) calculateHandMovementValue(prevHandFrame!!, frameData) else 0f
                    prevHandFrame = frameData

                    recentMovements.addLast(instantMovement)
                    if (recentMovements.size > 5) {
                        recentMovements.removeFirst()
                    }
                    movementValue = recentMovements.average().toFloat()

                    if (movementValue >= MOTION_START_SPEED) {
                        lastMotionTime = now
                    }

                    if (movementValue < STILL_THRESHOLD) {
                        if (stillStartTime == 0L) {
                            stillStartTime = now
                        }
                    } else {
                        stillStartTime = 0L
                    }

                    if (!isSegmentCollecting) {
                        if (movementValue >= MOTION_START_SPEED) {
                            isSegmentCollecting = true
                            lastMotionTime = now
                            segmentStartTime = now
                            activeSegment.clear()
                            // Keep the handshape seen right before the motion (start-letter check)
                            while (segmentStaticLetters.size > PRE_MOTION_LETTERS) segmentStaticLetters.removeAt(0)
                            val preRollCount = minOf(5, rollingBuffer.size)
                            val bufferList = rollingBuffer.toList()
                            for (k in (bufferList.size - preRollCount) until bufferList.size) {
                                activeSegment.add(bufferList[k])
                            }
                        }
                    } else {
                        activeSegment.add(frameData)
                        if (now - lastMotionTime >= PAUSE_GRACE_MS) {
                            finishSegment(idleFramesToTrim = 0)
                        }
                    }
                } else {
                    prevHandFrame = null
                    stillStartTime = 0L
                    recentMovements.clear()
                    if (!isSegmentCollecting) segmentStaticLetters.clear()
                    if (isSegmentCollecting) {
                        missedFrameCounter++
                        if (missedFrameCounter >= 4) {
                            finishSegment(idleFramesToTrim = 0)
                        }
                    }
                }
            }

            if (currentMode == "translate") {
                val frameData = normalizeHandLandmarks(landmarks, handednesses)

                val handPointsList = mutableListOf<List<Float>>()
                for (i in landmarks.indices) {
                    val hand = landmarks[i]
                    if (hand.size != 21) continue
                    val pts = ArrayList<Float>(42)
                    for (landmark in hand) {
                        var rx = landmark.x()
                        var ry = landmark.y()
                        when (lastRotationDegrees) {
                            90 -> { rx = 1.0f - landmark.y(); ry = landmark.x() }
                            270 -> { rx = landmark.y(); ry = 1.0f - landmark.x() }
                            180 -> { rx = 1.0f - landmark.x(); ry = 1.0f - landmark.y() }
                        }
                        val finalX = if (cameraSelector == CameraSelector.DEFAULT_FRONT_CAMERA && !isVideoImportActive) (1.0f - rx) else rx
                        pts.add(finalX)
                        pts.add(ry)
                    }
                    handPointsList.add(pts)
                }

                val facePoints = mutableListOf<Float>()
                val faceLandmarks = faceExpressionHelper?.currentLandmarks ?: emptyList()
                if (faceLandmarks.isNotEmpty()) {
                    for (i in faceLandmarks.indices step 2) {
                        val rawX = faceLandmarks[i].toFloat()
                        val rawY = faceLandmarks[i + 1].toFloat()
                        val finalX = if (cameraSelector == CameraSelector.DEFAULT_FRONT_CAMERA && !isVideoImportActive) (1.0f - rawX) else rawX
                        facePoints.add(finalX)
                        facePoints.add(rawY)
                    }
                }

                val isMotionActive = isSegmentCollecting || (motionSegmentEndTime != 0L && (now - motionSegmentEndTime < SETTLE_MS))
                val isStillFor250ms = stillStartTime != 0L && (now - stillStartTime >= STILL_HOLD_MS)

                if (handDetected) {
                    var predictedLetter: String? = null
                    var predictedConfidence: Float? = null

                    if (detectMode == "static") {
                        try {
                            signClassifier?.classify(frameData.copyOfRange(0, 84), landmarks.size)?.let { (letter, confidence) ->
                                if (confidence >= CONFIDENCE_THRESHOLD) {
                                    predictedLetter = letter
                                    predictedConfidence = confidence
                                }
                                logStaticMode(letter, confidence, predictedLetter != null)
                            } ?: logStaticMode("-", 0f, false, reason = "Classifier returned null")
                        } catch (e: Exception) {
                            Log.e("MainActivity", "Error during static classification", e)
                            logStaticMode("-", 0f, false, reason = "Exception: ${e.message}")
                        }
                    } else if (detectMode == "motion") {
                        // Skip static classification in motionOnly mode
                    } else {
                        try {
                            signClassifier?.classify(frameData.copyOfRange(0, 84), landmarks.size)?.let { (letter, confidence) ->
                                segmentStaticLetters.add(if (confidence >= CONFIDENCE_THRESHOLD) letter else "-")
                                if (!isSegmentCollecting && segmentStaticLetters.size > PRE_MOTION_LETTERS) segmentStaticLetters.removeAt(0)
                                // Only send static letters while the hand is not in a motion
                                if (confidence >= CONFIDENCE_THRESHOLD && !isMotionActive) {
                                    predictedLetter = letter
                                    predictedConfidence = confidence
                                    Log.d("MainActivity", "Predicted: $letter ($confidence)")
                                }
                            }
                        } catch (e: Exception) {
                            Log.e("MainActivity", "Error during classification", e)
                        }
                    }

                    runOnUiThread {
                        val currentExpression = faceExpressionHelper?.currentLabel ?: "None"
                        if (predictedLetter == null || predictedConfidence == null) {
                            predictionSink?.success(mapOf("letter" to "-", "confidence" to null, "detected" to true, "landmarks" to handPointsList, "expression" to currentExpression, "face" to facePoints))
                        } else {
                            predictionSink?.success(mapOf("letter" to predictedLetter, "confidence" to predictedConfidence, "detected" to true, "landmarks" to handPointsList, "expression" to currentExpression, "face" to facePoints))
                        }
                    }
                } else {
                    if (detectMode == "static") {
                        logStaticMode("-", 0f, false, reason = "No hand detected")
                    }
                    runOnUiThread {
                        val currentExpression = faceExpressionHelper?.currentLabel ?: "None"
                        predictionSink?.success(mapOf("letter" to "-", "confidence" to null, "detected" to false, "landmarks" to emptyList<List<Float>>(), "expression" to currentExpression, "face" to facePoints))
                    }
                }
            }
        }
        cameraExecutor = Executors.newSingleThreadExecutor()
    }



    private fun normalizeHandLandmarks(
        landmarks: List<List<NormalizedLandmark>>,
        handednesses: List<List<Category>>
    ): FloatArray {
        val frameData = FloatArray(88) { 0f }
        val isFrontCamera = (cameraSelector == CameraSelector.DEFAULT_FRONT_CAMERA && !isVideoImportActive)
        for (i in landmarks.indices) {
            val hand = landmarks[i]
            if (hand.isEmpty()) continue
            val handednessList = handednesses.getOrNull(i)
            val handedness = handednessList?.getOrNull(0)
            val rawIsLeft = handedness?.categoryName() == "Left"
            val isLeft = if (isFrontCamera) rawIsLeft else !rawIsLeft
            val offset = if (isLeft) 0 else 42
            val wristOffset = if (isLeft) 84 else 86

            val wristX = hand[0].x()
            val wristY = hand[0].y()

            var rx = wristX
            var ry = wristY
            when (lastRotationDegrees) {
                90 -> { rx = 1.0f - wristY; ry = wristX }
                270 -> { rx = wristY; ry = 1.0f - wristX }
                180 -> { rx = 1.0f - wristX; ry = 1.0f - wristY }
            }
            val finalWristX = if (isFrontCamera) (1.0f - rx) else rx
            val finalWristY = ry

            frameData[wristOffset] = finalWristX
            frameData[wristOffset + 1] = finalWristY

            val mcpX = if (hand.size > 9) hand[9].x() else wristX
            val mcpY = if (hand.size > 9) hand[9].y() else wristY

            val dx = mcpX - wristX
            val dy = mcpY - wristY
            val distance = Math.hypot(dx.toDouble(), dy.toDouble()).toFloat()
            val scale = if (distance > 1e-6f) distance else 1.0f

            val numLandmarks = minOf(21, hand.size)
            for (j in 0 until numLandmarks) {
                val landmark = hand[j]
                val normX = if (isFrontCamera) {
                    (landmark.x() - wristX) / scale
                } else {
                    -(landmark.x() - wristX) / scale
                }
                val normY = if (isFrontCamera) {
                    (landmark.y() - wristY) / scale
                } else {
                    -(landmark.y() - wristY) / scale
                }
                frameData[offset + (j * 2)] = normX
                frameData[offset + (j * 2) + 1] = normY
            }
        }
        return frameData
    }

    // Clip frame = 88 hand features + 29 face/body location features + 6 head features.
    // Extra layout: [88..101] left hand, [102..115] right hand, [116] no-face flag (1 = no face info).
    // Per hand (14): wrist (x,y) and index tip (x,y) relative to the nose, in face widths;
    // index-tip distance (face widths) to forehead, nose, mouth, chin, est. chest,
    // screen-left cheek, screen-right cheek, est. screen-left shoulder, est. screen-right shoulder;
    // hand size (wrist -> middle MCP) / face width (bigger = hand closer to the camera).
    // Chest and shoulders are estimated from the face, no pose model.
    // Head (6): [117] nose x, [118] nose y (screen, 0..1), [119] yaw (turn), [120] pitch (nod),
    // [121] roll (tilt, radians), [122] no-head flag (1 = no head info).
    private fun buildClipFrame(
        landmarks: List<List<NormalizedLandmark>>,
        handednesses: List<List<Category>>
    ): FloatArray {
        val frame = normalizeHandLandmarks(landmarks, handednesses).copyOf(CLIP_FRAME_SIZE)
        val flagIdx = 88 + CLIP_FACE_FEATURES - 1
        val headBase = 88 + CLIP_FACE_FEATURES
        val headFlagIdx = CLIP_FRAME_SIZE - 1
        frame[flagIdx] = 1f
        frame[headFlagIdx] = 1f

        val nowMs = SystemClock.elapsedRealtime()
        val current = faceExpressionHelper?.currentLandmarks ?: emptyList()
        if (current.size >= 455 * 2) {
            lastGoodFace = current
            lastGoodFaceTime = nowMs
        }
        if (nowMs - lastGoodFaceTime > FACE_HOLD_MS) return frame
        val face = lastGoodFace
        if (face.size < 455 * 2) return frame
        val upright = lastRotationDegrees == 90 || lastRotationDegrees == 270
        val w = (if (upright) lastImageHeight else lastImageWidth).toFloat()
        val h = (if (upright) lastImageWidth else lastImageHeight).toFloat()
        if (w <= 0f || h <= 0f) return frame
        val isFrontCamera = (cameraSelector == CameraSelector.DEFAULT_FRONT_CAMERA && !isVideoImportActive)

        fun dist(a: Pair<Float, Float>, b: Pair<Float, Float>) =
            Math.hypot((a.first - b.first).toDouble(), (a.second - b.second).toDouble()).toFloat()
        fun facePt(i: Int): Pair<Float, Float> {
            val x = face[i * 2].toFloat()
            return Pair((if (isFrontCamera) 1f - x else x) * w, face[i * 2 + 1].toFloat() * h)
        }

        val c1 = facePt(234)
        val c2 = facePt(454)
        val faceW = dist(c1, c2)
        if (faceW < 1e-3f) return frame
        val nose = facePt(1)
        val forehead = facePt(10)
        val chin = facePt(152)
        val faceH = dist(forehead, chin)
        val (leftCheek, rightCheek) = if (c1.first <= c2.first) Pair(c1, c2) else Pair(c2, c1)
        val chest = Pair(chin.first, chin.second + CHEST_BELOW_CHIN * faceH)
        val shoulderY = chin.second + SHOULDER_BELOW_CHIN * faceH
        val leftShoulder = Pair(chin.first - SHOULDER_SIDE * faceW, shoulderY)
        val rightShoulder = Pair(chin.first + SHOULDER_SIDE * faceW, shoulderY)
        val anchors = listOf(forehead, nose, facePt(13), chin, chest, leftCheek, rightCheek, leftShoulder, rightShoulder)

        frame[flagIdx] = 0f

        val e1 = facePt(33)
        val e2 = facePt(263)
        val (leftEye, rightEye) = if (e1.first <= e2.first) Pair(e1, e2) else Pair(e2, e1)
        val eyeMidY = (leftEye.second + rightEye.second) / 2f
        frame[headBase] = nose.first / w
        frame[headBase + 1] = nose.second / h
        frame[headBase + 2] = (nose.first - (leftCheek.first + rightCheek.first) / 2f) / faceW
        frame[headBase + 3] = if (faceH > 1e-3f) (nose.second - eyeMidY) / faceH else 0f
        frame[headBase + 4] = Math.atan2((rightEye.second - leftEye.second).toDouble(), (rightEye.first - leftEye.first).toDouble()).toFloat()
        frame[headFlagIdx] = 0f

        for (i in landmarks.indices) {
            val hand = landmarks[i]
            if (hand.size < 21) continue
            val rawIsLeft = handednesses.getOrNull(i)?.getOrNull(0)?.categoryName() == "Left"
            val isLeft = if (isFrontCamera) rawIsLeft else !rawIsLeft
            val base = 88 + (if (isLeft) 0 else 14)

            fun handPt(idx: Int): Pair<Float, Float> {
                var rx = hand[idx].x()
                var ry = hand[idx].y()
                when (lastRotationDegrees) {
                    90 -> { rx = 1.0f - hand[idx].y(); ry = hand[idx].x() }
                    270 -> { rx = hand[idx].y(); ry = 1.0f - hand[idx].x() }
                    180 -> { rx = 1.0f - hand[idx].x(); ry = 1.0f - hand[idx].y() }
                }
                return Pair((if (isFrontCamera) 1f - rx else rx) * w, ry * h)
            }
            val wrist = handPt(0)
            val tip = handPt(8)
            frame[base] = (wrist.first - nose.first) / faceW
            frame[base + 1] = (wrist.second - nose.second) / faceW
            frame[base + 2] = (tip.first - nose.first) / faceW
            frame[base + 3] = (tip.second - nose.second) / faceW
            anchors.forEachIndexed { k, a -> frame[base + 4 + k] = dist(tip, a) / faceW }
            frame[base + 13] = dist(wrist, handPt(9)) / faceW
        }
        return frame
    }

    // For the "Clip saved" log: which face/body spot each hand's index tip was closest to, most often.
    // Uses the anchor distances written by buildClipFrame. Log only; nothing is saved from this.
    private fun clipNearSummary(frames: List<FloatArray>): String {
        if (frames.isEmpty() || frames[0].size < CLIP_FRAME_SIZE) return "near=n/a"
        val names = listOf("forehead", "nose", "mouth", "chin", "chest", "left cheek", "right cheek", "left shoulder", "right shoulder")
        val flagIdx = CLIP_FRAME_SIZE - 1
        val faceFrames = frames.count { it[flagIdx] == 0f }
        if (faceFrames == 0) return "near=no face"

        fun nearFor(base: Int): String? {
            val counts = IntArray(names.size)
            for (f in frames) {
                if (f[flagIdx] != 0f || f[base + 13] <= 0f) continue // no face, or this hand not seen
                var best = 0
                for (k in 1 until names.size) if (f[base + 4 + k] < f[base + 4 + best]) best = k
                counts[best]++
            }
            val top = counts.indices.maxByOrNull { counts[it] } ?: return null
            return if (counts[top] == 0) null else names[top]
        }

        val parts = listOfNotNull(nearFor(88)?.let { "L=$it" }, nearFor(102)?.let { "R=$it" })
        val near = if (parts.isEmpty()) "near=?" else "near=" + parts.joinToString(", ")
        return "$near (face in $faceFrames/${frames.size} frames)"
    }

    private fun calculateHandMovementValue(prev: FloatArray, curr: FloatArray): Float {
        var totalDist = 0f
        var count = 0

        val leftPrevPresent = prev.sliceArray(0..41).any { it != 0f }
        val leftCurrPresent = curr.sliceArray(0..41).any { it != 0f }
        if (leftPrevPresent && leftCurrPresent) {
            for (j in 0 until 21) {
                val dx = curr[j * 2] - prev[j * 2]
                val dy = curr[j * 2 + 1] - prev[j * 2 + 1]
                totalDist += Math.hypot(dx.toDouble(), dy.toDouble()).toFloat()
                count++
            }
            if ((prev[84] != 0f || prev[85] != 0f) && (curr[84] != 0f || curr[85] != 0f)) {
                val dx = curr[84] - prev[84]
                val dy = curr[85] - prev[85]
                totalDist += Math.hypot(dx.toDouble(), dy.toDouble()).toFloat()
                count++
            }
        }

        val rightPrevPresent = prev.sliceArray(42..83).any { it != 0f }
        val rightCurrPresent = curr.sliceArray(42..83).any { it != 0f }
        if (rightPrevPresent && rightCurrPresent) {
            for (j in 0 until 21) {
                val dx = curr[42 + j * 2] - prev[42 + j * 2]
                val dy = curr[42 + j * 2 + 1] - prev[42 + j * 2 + 1]
                totalDist += Math.hypot(dx.toDouble(), dy.toDouble()).toFloat()
                count++
            }
            if ((prev[86] != 0f || prev[87] != 0f) && (curr[86] != 0f || curr[87] != 0f)) {
                val dx = curr[86] - prev[86]
                val dy = curr[87] - prev[87]
                totalDist += Math.hypot(dx.toDouble(), dy.toDouble()).toFloat()
                count++
            }
        }

        return if (count > 0) totalDist / count else 0f
    }

    private fun finishSegment(idleFramesToTrim: Int) {
        if (detectMode == "static") {
            isSegmentCollecting = false
            activeSegment.clear()
            segmentStaticLetters.clear()
            return
        }
        isSegmentCollecting = false
        val trimCount = minOf(idleFramesToTrim, activeSegment.size)
        val trimmedSegment = if (trimCount > 0) {
            activeSegment.subList(0, activeSegment.size - trimCount).toList()
        } else {
            activeSegment.toList()
        }
        activeSegment.clear()
        idleFrameCounter = 0
        missedFrameCounter = 0

        val originalLength = trimmedSegment.size
        if (originalLength < MIN_SEGMENT_FRAMES) {
            motionSegmentEndTime = SystemClock.elapsedRealtime()
            Log.i("CLIP", "Motion blocked: segment too short ($originalLength frames < $MIN_SEGMENT_FRAMES)")
            return
        }

        val resampled = resampleSegment(trimmedSegment, RESAMPLED_FRAMES_COUNT)
        capturedSegment = resampled

        if (currentMode == "record" && isClipMode) {
            runOnUiThread {
                val label = getSanitizedLabel()
                if (label.isEmpty()) return@runOnUiThread
                if (isTwoHandsMode) {
                    val twoHandFramesCount = trimmedSegment.count { (it[84] != 0f || it[85] != 0f) && (it[86] != 0f || it[87] != 0f) }
                    if (twoHandFramesCount.toFloat() / trimmedSegment.size.toFloat() < 0.80f) {
                        Toast.makeText(this, "Skipped: 1 hand", Toast.LENGTH_SHORT).show()
                        return@runOnUiThread
                    }
                }
                val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss_SSS", Locale.getDefault()).format(Date())
                val fileName = "${label}_clip_$timestamp.csv"
                try {
                    val file = File(getExternalFilesDir(null), fileName)
                    FileOutputStream(file).use { output ->
                        resampled.forEach { frame -> output.write((frame.joinToString(",") + "\n").toByteArray()) }
                    }
                    lastSavedFiles = listOf(file)
                    if (isVideoImportActive) {
                        importedSavedCount += resampled.size
                        val count = importedSavedCount
                        if (::recordHandChip.isInitialized) {
                            recordHandChip.text = "Saved: $count frames"
                        }
                    }
                    if (isTwoHandsMode) {
                        showSaved2HNotification(label)
                    } else {
                        showSavedClipNotification(label)
                    }
                } catch (e: Exception) {
                    Log.e("MainActivity", "Failed to save clip CSV", e)
                }
            }
        } else {
            Log.d("MainActivity", "Segment captured: $originalLength frames")
            val interpreter = clipInterpreter
            if (interpreter != null) {
                try {
                    // Feed only as many features as the deployed model expects (88 for older models)
                    val featDim = interpreter.getInputTensor(0).shape().last()
                    val input = arrayOf(resampled.map { it.copyOf(featDim) }.toTypedArray())
                    val output = Array(1) { FloatArray(clipLabels.size.coerceAtLeast(1)) }
                    interpreter.run(input, output)
                    var probs = output[0]

                    // Check twice: signs with only old (no-face) clips are recognized better with face info hidden
                    if (featDim > 88) {
                        val hidden = arrayOf(resampled.map { f ->
                            f.copyOf(featDim).also { h ->
                                for (i in 88 until featDim) h[i] = 0f
                                if (88 + CLIP_FACE_FEATURES - 1 < featDim) h[88 + CLIP_FACE_FEATURES - 1] = 1f
                                if (CLIP_FRAME_SIZE - 1 < featDim) h[CLIP_FRAME_SIZE - 1] = 1f
                            }
                        }.toTypedArray())
                        val output2 = Array(1) { FloatArray(clipLabels.size.coerceAtLeast(1)) }
                        interpreter.run(hidden, output2)
                        if ((output2[0].maxOrNull() ?: 0f) > (probs.maxOrNull() ?: 0f)) {
                            Log.d("CLIP", "Using no-face check")
                            probs = output2[0]
                        }
                    }

                    var maxIdx = 0
                    var maxProb = probs[0]
                    for (i in 1 until probs.size) {
                        if (probs[i] > maxProb) {
                            maxProb = probs[i]
                            maxIdx = i
                        }
                    }

                    val topLabel = if (maxIdx in clipLabels.indices) clipLabels[maxIdx] else "Unknown"
                    val topProbStr = String.format(Locale.US, "%.4f", maxProb)
                    val probsStr = clipLabels.indices.map { idx ->
                        val l = clipLabels[idx]
                        val p = if (idx < probs.size) String.format(Locale.US, "%.4f", probs[idx]) else "0.0000"
                        "$l=$p"
                    }.joinToString(", ")

                    Log.i("CLIP", "Prediction: $topLabel ($topProbStr) probs=$probsStr")
                    val frameCount = trimmedSegment.size
                    // Handshape just before the motion + first frames of the motion
                    val startLetters = segmentStaticLetters.take(PRE_MOTION_LETTERS + 10).toList()
                    // Static letters are only tracked in S/M mode, so only check there
                    val expected: List<String> = if (detectMode != "both") emptyList() else when (topLabel.uppercase(Locale.ROOT)) {
                        "J" -> listOf("I")
                        "Z" -> listOf("V")
                        "Ñ" -> listOf("N", "U")
                        else -> emptyList()
                    }

                    var wristTravel = 0f
                    for (k in 0 until trimmedSegment.size - 1) {
                        val prev = trimmedSegment[k]
                        val curr = trimmedSegment[k + 1]
                        var maxD = 0f
                        if ((prev[84] != 0f || prev[85] != 0f) && (curr[84] != 0f || curr[85] != 0f)) {
                            val dist = Math.hypot((curr[84] - prev[84]).toDouble(), (curr[85] - prev[85]).toDouble()).toFloat()
                            if (dist > maxD) maxD = dist
                        }
                        if ((prev[86] != 0f || prev[87] != 0f) && (curr[86] != 0f || curr[87] != 0f)) {
                            val dist = Math.hypot((curr[86] - prev[86]).toDouble(), (curr[87] - prev[87]).toDouble()).toFloat()
                            if (dist > maxD) maxD = dist
                        }
                        wristTravel += maxD
                    }
                    val travelStr = String.format(Locale.US, "%.4f", wristTravel)
                    val hasExpectedStart = if (expected.isEmpty()) true else startLetters.any { it in expected }
                    val minConfidence = if (expected.isEmpty()) 0.75f else 0.80f
                    val accepted = maxProb >= minConfidence && hasExpectedStart && frameCount >= MIN_CLIP_FRAMES && wristTravel >= MIN_CLIP_TRAVEL

                    if (accepted) {
                        motionSegmentEndTime = SystemClock.elapsedRealtime()
                        segmentStaticLetters.clear()
                    } else {
                        motionSegmentEndTime = SystemClock.elapsedRealtime()
                    }

                    Log.i("CLIP", "Top=$topLabel prob=$topProbStr startLetters=$startLetters accepted=$accepted frames=$frameCount travel=$travelStr")
                    val rejectReason = when {
                        maxProb < minConfidence -> "Low conf (${(maxProb * 100).toInt()}%)"
                        !hasExpectedStart -> "Start mismatch"
                        frameCount < MIN_CLIP_FRAMES -> "Too short ($frameCount f)"
                        wristTravel < MIN_CLIP_TRAVEL -> "Too still ($travelStr)"
                        else -> "Filtered"
                    }
                    if (!accepted) {
                        Log.i("CLIP", "Motion blocked ($topLabel): confidence=$topProbStr, travel=$travelStr, frames=$frameCount, reason=$rejectReason")
                    }

                    runOnUiThread {
                        if (accepted) {
                            val durationMs = SystemClock.elapsedRealtime() - segmentStartTime
                            predictionSink?.success(mapOf("motion" to topLabel, "confidence" to maxProb, "durationMs" to durationMs))
                        } else {
                            // Tell the app so it can warn about low-confidence / unrecognized signs
                            predictionSink?.success(mapOf("clip_ignored" to topLabel, "reason" to rejectReason, "confidence" to maxProb))
                        }
                    }
                } catch (e: Exception) {
                    Log.e("CLIP", "Error running CLIP prediction: ${e.message}", e)
                    runOnUiThread {
                        Toast.makeText(this, tr("Segment captured: $originalLength frames", "Nakuha ang galaw: $originalLength frames"), Toast.LENGTH_SHORT).show()
                    }
                }
            } else {
                runOnUiThread {
                    Toast.makeText(this, tr("Segment captured: $originalLength frames", "Nakuha ang galaw: $originalLength frames"), Toast.LENGTH_SHORT).show()
                }
            }
        }
    }

    private fun resampleSegment(segment: List<FloatArray>, targetLength: Int): List<FloatArray> {
        val n = segment.size
        if (n == 0) return emptyList()
        if (n == 1) {
            return List(targetLength) { segment[0].clone() }
        }
        val featureSize = segment[0].size
        val result = ArrayList<FloatArray>(targetLength)

        for (i in 0 until targetLength) {
            val position = i.toFloat() * (n - 1) / (targetLength - 1).toFloat()
            val idx0 = position.toInt().coerceIn(0, n - 1)
            val idx1 = (idx0 + 1).coerceIn(0, n - 1)
            val alpha = position - idx0

            val interpolated = FloatArray(featureSize)
            val frame0 = segment[idx0]
            val frame1 = segment[idx1]

            for (k in 0 until featureSize) {
                interpolated[k] = (1f - alpha) * frame0[k] + alpha * frame1[k]
            }
            result.add(interpolated)
        }
        return result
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
                    if (isFlashOn) updateFlash(false)
                    stopCamera()
                    cameraContainer.visibility = View.GONE
                    result.success(null)
                }
                "toggleFlash" -> {
                    val enable = call.argument<Boolean>("enable") ?: false
                    val usedScreen = updateFlash(enable)
                    result.success(if (usedScreen) "screen" else "torch")
                }
                "hasFlash" -> {
                    result.success(camera?.cameraInfo?.hasFlashUnit() == true)
                }
                "setLights" -> {
                    setLights(
                        torch = call.argument<Boolean>("torch") ?: false,
                        screen = call.argument<Boolean>("screen") ?: false,
                    )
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
                "setDetectMode" -> {
                    val mode = call.argument<String>("mode") ?: "both"
                    detectMode = mode
                    Log.d("MainActivity", "setDetectMode received: $detectMode")
                    rollingBuffer.clear()
                    rollingBuffer30.clear()
                    rollingBuffer30WristX.clear()
                    activeSegment.clear()
                    segmentStaticLetters.clear()
                    isSegmentCollecting = false
                    idleFrameCounter = 0
                    missedFrameCounter = 0
                    prevHandFrame = null
                    result.success(null)
                }
                "getTimer" -> {
                    result.success(selectedTimerSeconds)
                }
                "getAllLabels" -> {
                    try {
                        val staticLabels = assets.open("labels.txt").bufferedReader(Charsets.UTF_8).useLines { lines ->
                            lines.map { it.trim() }.filter { it.isNotEmpty() }.toList()
                        }
                        val clipLabelsAsset = assets.open("clip_labels.txt").bufferedReader(Charsets.UTF_8).useLines { lines ->
                            lines.map { it.trim() }.filter { it.isNotEmpty() }.toList()
                        }
                        val merged = (staticLabels + clipLabelsAsset).distinct()
                        result.success(merged)
                    } catch (e: Exception) {
                        Log.e("MainActivity", "Error reading label assets: ${e.message}", e)
                        result.error("LABEL_ERROR", e.message, null)
                    }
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

    private fun openDatasetManager() {
        runOnUiThread {
            stopCamera()
            if (::cameraContainer.isInitialized) {
                cameraContainer.visibility = View.GONE
            }
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                MethodChannel(messenger, CHANNEL).invokeMethod("openDatasetManager", null)
            }
        }
    }

    private fun setCameraMode(mode: String) {
        currentMode = mode
        runOnUiThread {
            if (::labelInput.isInitialized && ::recordButton.isInitialized && ::statusBadge.isInitialized && 
                ::cameraButtonsContainer.isInitialized && ::timerText.isInitialized) {
                val margin16 = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 16f, resources.displayMetrics).toInt()
                val margin88 = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 88f, resources.displayMetrics).toInt()
                val labelHeight = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 60f, resources.displayMetrics).toInt()
                val topInset = statusBarHeightPx()
                val labelTop = topInset + TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 60f, resources.displayMetrics).toInt()

                if (mode == "record") {
                    val labelParams = labelInput.layoutParams as FrameLayout.LayoutParams
                    labelParams.width = FrameLayout.LayoutParams.MATCH_PARENT
                    labelParams.height = labelHeight
                    labelParams.gravity = Gravity.TOP or Gravity.START
                    labelParams.setMargins(margin16, labelTop, margin88, 0)
                    labelInput.layoutParams = labelParams
                    labelInput.visibility = View.VISIBLE

                    recordButton.visibility = View.VISIBLE
                    timerText.visibility = View.GONE
                    statusBadge.visibility = View.GONE
                    if (::recordHandChip.isInitialized) {
                        val chipParams = recordHandChip.layoutParams as FrameLayout.LayoutParams
                        chipParams.gravity = Gravity.TOP or Gravity.START
                        chipParams.setMargins(margin16, topInset + margin16, 0, 0)
                        recordHandChip.layoutParams = chipParams
                        recordHandChip.visibility = View.VISIBLE
                    }

                    val btnParams = cameraButtonsContainer.layoutParams as FrameLayout.LayoutParams
                    btnParams.gravity = Gravity.CENTER_VERTICAL or Gravity.END
                    btnParams.setMargins(0, 0, margin16, 0)
                    cameraButtonsContainer.layoutParams = btnParams
                    cameraButtonsContainer.visibility = View.VISIBLE
                    
                    if (::flashButton.isInitialized) flashButton.visibility = View.VISIBLE
                    if (::datasetButton.isInitialized) datasetButton.visibility = View.VISIBLE
                    if (::faceButton.isInitialized) faceButton.visibility = View.GONE // FACE button hidden
                    if (::importButton.isInitialized) importButton.visibility = View.VISIBLE
                    if (::timerButton.isInitialized) timerButton.visibility = View.VISIBLE
                    if (::clipButton.isInitialized) clipButton.visibility = View.VISIBLE
                    if (::twoHandsButton.isInitialized) twoHandsButton.visibility = View.VISIBLE
                    if (::skeletonButton.isInitialized) skeletonButton.visibility = View.GONE
                    if (::powerButton.isInitialized) powerButton.visibility = View.GONE
                } else {
                    labelInput.visibility = View.GONE
                    recordButton.visibility = View.GONE
                    timerText.visibility = View.GONE
                    statusBadge.visibility = View.VISIBLE
                    if (::recordHandChip.isInitialized) recordHandChip.visibility = View.GONE
                    cameraButtonsContainer.visibility = View.VISIBLE
                    
                    if (::flashButton.isInitialized) flashButton.visibility = View.VISIBLE
                    if (::datasetButton.isInitialized) datasetButton.visibility = View.GONE
                    if (::faceButton.isInitialized) faceButton.visibility = View.GONE
                    if (::importButton.isInitialized) importButton.visibility = View.GONE
                    if (::timerButton.isInitialized) timerButton.visibility = View.GONE
                    if (::clipButton.isInitialized) clipButton.visibility = View.GONE
                    if (::twoHandsButton.isInitialized) twoHandsButton.visibility = View.GONE
                    if (::skeletonButton.isInitialized) skeletonButton.visibility = View.VISIBLE
                    if (::powerButton.isInitialized) powerButton.visibility = View.VISIBLE
                    
                    val marginPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 12f, resources.displayMetrics).toInt()
                    val btnParams = cameraButtonsContainer.layoutParams as FrameLayout.LayoutParams
                    btnParams.gravity = Gravity.TOP or Gravity.END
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
        val labelHeightPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 72f, resources.displayMetrics).toInt()
        val labelMarginLeftPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 16f, resources.displayMetrics).toInt()
        val labelMarginRightPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 88f, resources.displayMetrics).toInt()
        val cornerRadius24Px = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 24f, resources.displayMetrics)
        val horizontalPaddingPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 20f, resources.displayMetrics).toInt()

        labelInput = EditText(this).apply {
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, labelHeightPx).apply {
                gravity = Gravity.CENTER_VERTICAL or Gravity.START
                setMargins(labelMarginLeftPx, 0, labelMarginRightPx, 0)
            }
            hint = "Enter sign label"
            setHintTextColor(0x99FFFFFF.toInt())
            setTextColor(Color.WHITE)
            textSize = 20f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            gravity = Gravity.CENTER_VERTICAL
            background = GradientDrawable().apply {
                setColor(0xB30F172A.toInt())
                cornerRadius = cornerRadius24Px
                setStroke(TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 1.5f, resources.displayMetrics).toInt(), 0x993B82F6.toInt())
            }
            setPadding(horizontalPaddingPx, 0, horizontalPaddingPx, 0)
            setSingleLine(true)
            visibility = View.GONE
            isEnabled = true
        }
        cameraContainer.addView(labelInput)
        
        val recordButtonSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 96f, resources.displayMetrics).toInt()
        val recordBottomMargin = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 24f, resources.displayMetrics).toInt()
        recordButton = View(this).apply {
            layoutParams = FrameLayout.LayoutParams(recordButtonSize, recordButtonSize).apply {
                gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
                bottomMargin = recordBottomMargin
            }
            visibility = View.GONE
            setOnClickListener { toggleRecording() }
        }
        updateRecordButtonUI()
        cameraContainer.addView(recordButton)

        timerText = TextView(this).apply {
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
                bottomMargin = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 130f, resources.displayMetrics).toInt()
            }
            text = "00:00.000"
            setTextColor(Color.WHITE)
            textSize = 24f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setShadowLayer(12f, 0f, 2f, Color.BLACK)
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

        val chipMarginPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 16f, resources.displayMetrics).toInt()

        recordHandChip = TextView(this).apply {
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.TOP or Gravity.START
                setMargins(chipMarginPx, chipMarginPx, 0, 0)
            }
            setPadding(
                TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 12f, resources.displayMetrics).toInt(),
                TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 6f, resources.displayMetrics).toInt(),
                TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 12f, resources.displayMetrics).toInt(),
                TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 6f, resources.displayMetrics).toInt()
            )
            text = "No Hand"
            setTextColor(Color.WHITE)
            textSize = 13f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            background = GradientDrawable().apply {
                setColor(0xCCEF4444.toInt())
                cornerRadius = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 16f, resources.displayMetrics)
                setStroke(TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 1f, resources.displayMetrics).toInt(), 0x55FFFFFF)
            }
            elevation = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 4f, resources.displayMetrics)
            visibility = View.GONE
        }
        cameraContainer.addView(recordHandChip)

        val dp14 = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 14f, resources.displayMetrics)
        val dp16 = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 16f, resources.displayMetrics).toInt()
        val dp10 = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 10f, resources.displayMetrics).toInt()
        val dp12 = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 12f, resources.displayMetrics).toInt()
        val dp24 = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 24f, resources.displayMetrics).toInt()

        savedClipToastContainer = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
                bottomMargin = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 130f, resources.displayMetrics).toInt()
            }
            setPadding(dp16, dp10, dp16, dp10)
            background = GradientDrawable().apply {
                setColor(0xEE16A34A.toInt())
                cornerRadius = dp14
            }
            elevation = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 8f, resources.displayMetrics)
            visibility = View.GONE
        }

        val checkIcon = ImageView(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp24, dp24).apply {
                setMargins(0, 0, dp12, 0)
            }
            val resId = resources.getIdentifier("ic_check", "drawable", packageName)
            if (resId != 0) setImageResource(resId)
        }
        savedClipToastContainer.addView(checkIcon)

        val textLayout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
        }

        savedClipToastTitleText = TextView(this).apply {
            text = "Saved: "
            setTextColor(Color.WHITE)
            textSize = 16f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        textLayout.addView(savedClipToastTitleText)

        savedClipToastSubtitleText = TextView(this).apply {
            text = "Total clips: 0"
            setTextColor(0xEEFFFFFF.toInt())
            textSize = 13f
        }
        textLayout.addView(savedClipToastSubtitleText)

        savedClipToastContainer.addView(textLayout)

        val deleteSavedButton = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply {
                setMargins(dp16, 0, 0, 0)
            }
            text = "DELETE"
            setTextColor(Color.WHITE)
            textSize = 14f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setPadding(dp12, dp10, dp12, dp10)
            background = GradientDrawable().apply {
                setColor(0xFFDC2626.toInt())
                cornerRadius = dp14
            }
            setOnClickListener { deleteLastSaved() }
        }
        savedClipToastContainer.addView(deleteSavedButton)
        cameraContainer.addView(savedClipToastContainer)
    }

    private fun deleteLastSaved() {
        val files = lastSavedFiles
        lastSavedFiles = emptyList()
        val deleted = files.count { it.exists() && it.delete() }
        savedClipToastRunnable?.let { savedClipToastHandler.removeCallbacks(it) }
        savedClipToastContainer.visibility = View.GONE
        Toast.makeText(this, if (deleted > 0) "Deleted last recording" else "Nothing to delete", Toast.LENGTH_SHORT).show()
    }

    private fun showSavedNotification(title: String, subtitle: String) {
        runOnUiThread {
            if (!::savedClipToastContainer.isInitialized) return@runOnUiThread

            savedClipToastTitleText.text = title
            savedClipToastSubtitleText.text = subtitle

            savedClipToastRunnable?.let { savedClipToastHandler.removeCallbacks(it) }
            savedClipToastContainer.visibility = View.VISIBLE

            savedClipToastRunnable = Runnable {
                savedClipToastContainer.visibility = View.GONE
            }
            savedClipToastHandler.postDelayed(savedClipToastRunnable!!, 4000L)
        }
    }

    private fun showSavedClipNotification(label: String) {
        val externalDir = getExternalFilesDir(null)
        val totalClips = externalDir?.listFiles()?.count {
            it.isFile && it.name.startsWith("${label}_clip_") && it.name.endsWith(".csv")
        } ?: 0

        showSavedNotification("Saved: $label", "Total clips: $totalClips")
    }

    private fun showSavedStaticNotification(label: String) {
        val externalDir = getExternalFilesDir(null)
        val staticTotal = externalDir?.listFiles()?.count {
            it.isFile &&
            it.name.startsWith("${label}_") &&
            it.name.endsWith(".csv") &&
            !it.name.contains("_clip_") &&
            !it.name.contains("_face_")
        } ?: 0

        showSavedNotification("Saved: $label", "Static total: $staticTotal")
    }

    private fun showSaved2HNotification(label: String) {
        val externalDir = getExternalFilesDir(null)
        val twoHTotal = if (isClipMode) {
            externalDir?.listFiles()?.count {
                it.isFile && it.name.startsWith("${label}_clip_") && it.name.endsWith(".csv")
            } ?: 0
        } else {
            externalDir?.listFiles()?.count {
                it.isFile &&
                it.name.startsWith("${label}_") &&
                it.name.endsWith(".csv") &&
                !it.name.contains("_clip_") &&
                !it.name.contains("_face_")
            } ?: 0
        }

        showSavedNotification("Saved: $label", "2H total: $twoHTotal")
    }

    private fun showSavedFaceNotification(label: String) {
        val externalDir = getExternalFilesDir(null)
        val faceTotal = externalDir?.listFiles()?.count {
            it.isFile && it.name.startsWith("${label}_face_") && it.name.endsWith(".csv")
        } ?: 0

        showSavedNotification("Saved face: $label", "Face total: $faceTotal")
    }

    private fun setupTranslationUI() {
        val marginPx = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 12f, resources.displayMetrics).toInt()
        val margin16 = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 16f, resources.displayMetrics).toInt()
        val buttonSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 56f, resources.displayMetrics).toInt()
        val gap12 = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 12f, resources.displayMetrics).toInt()
        val buttonPadding = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 14f, resources.displayMetrics).toInt()

        statusBadge = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.TOP or Gravity.START
                setMargins(marginPx, marginPx, 0, 0)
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
            text = "No Hand detected"
            setTextColor(Color.WHITE)
            textSize = 12f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        statusBadge.addView(statusText)
        cameraContainer.addView(statusBadge)

        // Native camera control buttons
        cameraButtonsContainer = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT).apply {
                gravity = Gravity.CENTER_VERTICAL or Gravity.END
                setMargins(0, 0, margin16, 0)
            }
            visibility = View.GONE
        }

        flashButton = ImageButton(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = gap12 }
            scaleType = ImageView.ScaleType.CENTER_INSIDE
            setPadding(buttonPadding, buttonPadding, buttonPadding, buttonPadding)
            background = circleButtonBg(0x66000000)
            val resId = resources.getIdentifier("ic_flash", "drawable", packageName)
            if (resId != 0) setImageResource(resId)
            setOnClickListener { toggleFlash() }
        }

        datasetButton = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = gap12 }
            gravity = Gravity.CENTER
            textSize = 12f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setTextColor(Color.WHITE)
            background = circleButtonBg(0x66000000)
            setIconLabel(this, "ic_folder")
            text = "DATA"
            setOnClickListener { openDatasetManager() }
            visibility = View.GONE
        }

        faceButton = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = gap12 }
            gravity = Gravity.CENTER
            textSize = 12f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setTextColor(Color.WHITE)
            background = circleButtonBg(if (isFaceMode) 0xFF2B6BFF.toInt() else 0x66000000)
            text = "FACE"
            setOnClickListener { toggleFaceMode() }
            visibility = View.GONE
        }

        importButton = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = gap12 }
            gravity = Gravity.CENTER
            textSize = 10f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setTextColor(Color.WHITE)
            background = circleButtonBg(if (isVideoImportActive) 0xFF2B6BFF.toInt() else 0x66000000)
            setIconLabel(this, "ic_upload")
            text = "IMPORT"
            setOnClickListener { toggleVideoImport() }
            visibility = View.GONE
        }

        timerButton = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = gap12 }
            gravity = Gravity.CENTER
            textSize = 11f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setTextColor(Color.WHITE)
            background = circleButtonBg(0x66000000)
            setIconLabel(this, "ic_timer")
            text = "OFF"
            setOnClickListener { cycleTimerOption() }
            visibility = View.GONE
        }

        clipButton = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = gap12 }
            gravity = Gravity.CENTER
            textSize = 12f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setTextColor(Color.WHITE)
            background = circleButtonBg(if (isClipMode) 0xFF2B6BFF.toInt() else 0x66000000)
            setIconLabel(this, "ic_clip")
            text = "CLIP"
            setOnClickListener { toggleClipMode() }
            visibility = View.GONE
        }

        twoHandsButton = TextView(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = gap12 }
            gravity = Gravity.CENTER
            textSize = 12f
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setTextColor(Color.WHITE)
            background = circleButtonBg(if (isTwoHandsMode) 0xFF2B6BFF.toInt() else 0x66000000)
            setIconLabel(this, "ic_hands")
            text = "2H"
            setOnClickListener { toggleTwoHandsMode() }
            visibility = View.GONE
        }

        skeletonButton = ImageButton(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize).apply { bottomMargin = gap12 }
            scaleType = ImageView.ScaleType.CENTER_INSIDE
            setPadding(buttonPadding, buttonPadding, buttonPadding, buttonPadding)
            background = circleButtonBg(if (isSkeletonVisible) 0xFF2B6BFF.toInt() else 0x66000000)
            val resId = resources.getIdentifier(if (isSkeletonVisible) "ic_eye_open" else "ic_eye_closed", "drawable", packageName)
            if (resId != 0) setImageResource(resId)
            setOnClickListener { toggleSkeleton() }
        }

        powerButton = ImageButton(this).apply {
            layoutParams = LinearLayout.LayoutParams(buttonSize, buttonSize)
            scaleType = ImageView.ScaleType.CENTER_INSIDE
            setPadding(buttonPadding, buttonPadding, buttonPadding, buttonPadding)
            background = circleButtonBg(0xFF2B6BFF.toInt())
            val resId = resources.getIdentifier("ic_power", "drawable", packageName)
            if (resId != 0) setImageResource(resId)
            setOnClickListener { toggleCameraActiveState() }
        }
        
        cameraButtonsContainer.addView(flashButton)
        cameraButtonsContainer.addView(datasetButton)
        cameraButtonsContainer.addView(faceButton)
        cameraButtonsContainer.addView(importButton)
        cameraButtonsContainer.addView(timerButton)
        cameraButtonsContainer.addView(clipButton)
        cameraButtonsContainer.addView(twoHandsButton)
        cameraButtonsContainer.addView(skeletonButton)
        cameraButtonsContainer.addView(powerButton)
        cameraContainer.addView(cameraButtonsContainer)
    }

    private fun toggleClipMode() {
        isClipMode = !isClipMode
        runOnUiThread {
            if (::clipButton.isInitialized) {
                clipButton.background = circleButtonBg(if (isClipMode) 0xFF2B6BFF.toInt() else 0x66000000)
            }
        }
        val status = if (isClipMode) "ON" else "OFF"
        Toast.makeText(this, "Clip Mode: $status", Toast.LENGTH_SHORT).show()
    }

    private fun toggleTwoHandsMode() {
        isTwoHandsMode = !isTwoHandsMode
        runOnUiThread {
            if (::twoHandsButton.isInitialized) {
                twoHandsButton.background = circleButtonBg(if (isTwoHandsMode) 0xFF2B6BFF.toInt() else 0x66000000)
            }
        }
        val status = if (isTwoHandsMode) "ON" else "OFF"
        Toast.makeText(this, "2H Mode: $status", Toast.LENGTH_SHORT).show()
    }

    private fun toggleFaceMode() {
        isFaceMode = !isFaceMode
        runOnUiThread {
            if (::faceButton.isInitialized) {
                faceButton.background = circleButtonBg(if (isFaceMode) 0xFF2B6BFF.toInt() else 0x66000000)
            }
        }
        val status = if (isFaceMode) "ON" else "OFF"
        Toast.makeText(this, "Face Mode: $status", Toast.LENGTH_SHORT).show()
    }

    private fun toggleVideoImport() {
        if (isVideoImportActive) {
            stopVideoImport()
        } else {
            try {
                val intent = android.content.Intent(android.content.Intent.ACTION_GET_CONTENT).apply {
                    type = "video/*"
                }
                startActivityForResult(intent, VIDEO_PICKER_REQUEST_CODE)
            } catch (e: Exception) {
                Log.e("MainActivity", "Error launching video picker", e)
                Toast.makeText(this, "Failed to open video picker", Toast.LENGTH_SHORT).show()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: android.content.Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == VIDEO_PICKER_REQUEST_CODE && resultCode == RESULT_OK) {
            val uri = data?.data
            if (uri != null) {
                startVideoImport(uri)
            }
        }
    }

    private fun startVideoImport(uri: Uri) {
        stopCamera()
        isVideoImportActive = true
        videoUri = uri
        handOverlay.isFrontCamera = false

        runOnUiThread {
            if (::importButton.isInitialized) {
                importButton.background = circleButtonBg(0xFF2B6BFF.toInt())
            }
            viewFinder.visibility = View.INVISIBLE

            if (videoTextureView == null) {
                videoTextureView = TextureView(this).apply {
                    layoutParams = FrameLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.MATCH_PARENT
                    )
                }
                val handOverlayIndex = cameraContainer.indexOfChild(handOverlay)
                if (handOverlayIndex >= 0) {
                    cameraContainer.addView(videoTextureView, handOverlayIndex)
                } else {
                    cameraContainer.addView(videoTextureView, 0)
                }
            } else {
                videoTextureView?.visibility = View.VISIBLE
            }

            videoTextureView?.surfaceTextureListener = object : TextureView.SurfaceTextureListener {
                override fun onSurfaceTextureAvailable(surface: SurfaceTexture, width: Int, height: Int) {
                    playImportedVideo(surface, uri)
                }
                override fun onSurfaceTextureSizeChanged(surface: SurfaceTexture, width: Int, height: Int) {
                    mediaPlayer?.let { mp ->
                        if (mp.videoWidth > 0 && mp.videoHeight > 0) {
                            adjustTextureViewSize(mp.videoWidth, mp.videoHeight)
                        }
                    }
                }
                override fun onSurfaceTextureDestroyed(surface: SurfaceTexture): Boolean = true
                override fun onSurfaceTextureUpdated(surface: SurfaceTexture) {}
            }

            if (videoTextureView?.isAvailable == true) {
                videoTextureView?.surfaceTexture?.let { playImportedVideo(it, uri) }
            }
        }
    }

    private fun playImportedVideo(surfaceTexture: SurfaceTexture, uri: Uri) {
        try {
            mediaPlayer?.release()
            importedSavedCount = 0
            mediaPlayer = MediaPlayer().apply {
                setDataSource(applicationContext, uri)
                setSurface(Surface(surfaceTexture))
                isLooping = false
                setOnVideoSizeChangedListener { _, videoWidth, videoHeight ->
                    adjustTextureViewSize(videoWidth, videoHeight)
                }
                setOnCompletionListener {
                    onImportedVideoCompleted()
                }
                prepare()
                start()
                if (videoWidth > 0 && videoHeight > 0) {
                    adjustTextureViewSize(videoWidth, videoHeight)
                }
            }
            startVideoFrameProcessing()
        } catch (e: Exception) {
            Log.e("MainActivity", "Error playing imported video", e)
            runOnUiThread {
                Toast.makeText(this, "Failed to play video", Toast.LENGTH_SHORT).show()
                stopVideoImport()
            }
        }
    }

    private fun onImportedVideoCompleted() {
        stopVideoFrameProcessing()
        val label = getSanitizedLabel()
        val isLabelValid = label.isNotEmpty()

        if (isLabelValid) {
            if (isClipMode && activeSegment.isNotEmpty()) {
                finishSegment(idleFramesToTrim = 0)
            } else if (recordedFrames.isNotEmpty() || faceFrames.isNotEmpty()) {
                saveRecordedData()
            }
        } else {
            recordedFrames.clear()
            faceFrames.clear()
            activeSegment.clear()
        }

        val totalSaved = importedSavedCount
        isRecording = false
        updateRecordButtonUI()

        runOnUiThread {
            Toast.makeText(this, "Done", Toast.LENGTH_SHORT).show()
            if (::recordHandChip.isInitialized) {
                recordHandChip.text = "Done ($totalSaved saved)"
            }
        }
    }

    private fun adjustTextureViewSize(videoWidth: Int, videoHeight: Int) {
        val textureView = videoTextureView ?: return
        val viewWidth = cameraContainer.width.toFloat()
        val viewHeight = cameraContainer.height.toFloat()
        if (viewWidth == 0f || viewHeight == 0f || videoWidth <= 0 || videoHeight <= 0) return

        val scale = Math.max(viewWidth / videoWidth.toFloat(), viewHeight / videoHeight.toFloat())
        val fillWidth = videoWidth.toFloat() * scale
        val fillHeight = videoHeight.toFloat() * scale

        val matrix = android.graphics.Matrix()
        matrix.setScale(fillWidth / viewWidth, fillHeight / viewHeight, viewWidth / 2f, viewHeight / 2f)
        textureView.setTransform(matrix)
    }

    private fun startVideoFrameProcessing() {
        stopVideoFrameProcessing()
        videoFrameHandler = Handler(Looper.getMainLooper())
        videoFrameRunnable = object : Runnable {
            override fun run() {
                if (!isVideoImportActive) return
                val textureView = videoTextureView
                val mp = mediaPlayer
                if (textureView != null && mp != null && mp.isPlaying) {
                    val bitmap = textureView.bitmap
                    if (bitmap != null) {
                        lastImageWidth = bitmap.width
                        lastImageHeight = bitmap.height
                        lastRotationDegrees = 0
                        val timestampMs = System.currentTimeMillis()

                        detector?.detectLiveStream(bitmap, timestampMs)
                        faceExpressionHelper?.detect(bitmap, timestampMs)
                    }
                }
                videoFrameHandler?.postDelayed(this, 33L)
            }
        }
        videoFrameHandler?.post(videoFrameRunnable!!)
    }

    private fun stopVideoFrameProcessing() {
        videoFrameRunnable?.let { videoFrameHandler?.removeCallbacks(it) }
        videoFrameRunnable = null
        videoFrameHandler = null
    }

    private fun stopVideoImport() {
        isVideoImportActive = false
        stopVideoFrameProcessing()
        handOverlay.isFrontCamera = (cameraSelector == CameraSelector.DEFAULT_FRONT_CAMERA)

        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
            mediaPlayer = null
        } catch (e: Exception) {
            Log.e("MainActivity", "Error stopping mediaPlayer", e)
        }

        runOnUiThread {
            videoTextureView?.visibility = View.GONE
            viewFinder.visibility = View.VISIBLE

            if (::importButton.isInitialized) {
                importButton.background = circleButtonBg(0x66000000)
            }
            if (isCameraEnabled) {
                startCamera(useTexture = (currentMode == "translate"))
            }
        }
    }

    private fun toggleFlash() {
        updateFlash(!isFlashOn)
    }

    /** Auto light: flash if the camera has one, else the screen. Returns true when the screen is used. */
    private fun updateFlash(enable: Boolean): Boolean {
        val hasFlash = camera?.cameraInfo?.hasFlashUnit() == true
        setLights(torch = enable && hasFlash, screen = enable && !hasFlash)
        return enable && !hasFlash
    }

    /** Turns the camera flash and the screen light (max brightness) on/off separately. */
    private fun setLights(torch: Boolean, screen: Boolean) {
        isFlashOn = torch || screen
        try {
            if (camera?.cameraInfo?.hasFlashUnit() == true) camera?.cameraControl?.enableTorch(torch)
        } catch (e: Exception) {
            Log.e("MainActivity", "Error setting torch: ${e.message}")
        }
        runOnUiThread {
            window.attributes = window.attributes.apply {
                screenBrightness = if (screen) 1f else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
            }
            if (::flashButton.isInitialized) {
                flashButton.background = circleButtonBg(if (isFlashOn) 0xFF2B6BFF.toInt() else 0x66000000)
            }
        }
    }


    // Popup text in the app language (saved by the Flutter LanguageProvider).
    private fun tr(en: String, tl: String): String =
        if (getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                .getBoolean("flutter.isTagalog", false)) tl else en

    private fun toggleSkeleton() {
        isSkeletonVisible = !isSkeletonVisible
        handOverlay.isSkeletonVisible = isSkeletonVisible
        runOnUiThread {
            if (::skeletonButton.isInitialized) {
                skeletonButton.background = circleButtonBg(if (isSkeletonVisible) 0xFF2B6BFF.toInt() else 0x66000000)
                val resId = resources.getIdentifier(if (isSkeletonVisible) "ic_eye_open" else "ic_eye_closed", "drawable", packageName)
                if (resId != 0) skeletonButton.setImageResource(resId)
            }
        }
        val status = if (isSkeletonVisible) "ON" else "OFF"
        Toast.makeText(this, tr("Skeleton Landmarks: $status", "Guhit sa kamay: NAKA-$status"), Toast.LENGTH_SHORT).show()
    }

    private fun toggleCameraActiveState() {
        isCameraEnabled = !isCameraEnabled
        runOnUiThread {
            if (isCameraEnabled) {
                startCamera(useTexture = (currentMode == "translate"))
                if (currentMode != "translate") {
                    viewFinder.visibility = View.VISIBLE
                    handOverlay.visibility = View.VISIBLE
                    if (::recordHandChip.isInitialized && currentMode == "record") recordHandChip.visibility = View.VISIBLE
                }
                if (::flashButton.isInitialized) {
                    flashButton.alpha = 1.0f; skeletonButton.alpha = 1.0f
                    if (::datasetButton.isInitialized) datasetButton.alpha = 1.0f
                    flashButton.isEnabled = true; skeletonButton.isEnabled = true
                    if (::datasetButton.isInitialized) datasetButton.isEnabled = true
                    powerButton.background = circleButtonBg(0xFF2B6BFF.toInt())
                }
            } else {
                stopCamera()
                if (currentMode != "translate") {
                    viewFinder.visibility = View.INVISIBLE
                    handOverlay.visibility = View.INVISIBLE
                    if (::recordHandChip.isInitialized) recordHandChip.visibility = View.GONE
                }
                if (::flashButton.isInitialized) {
                    flashButton.alpha = 0.5f; skeletonButton.alpha = 0.5f
                    if (::datasetButton.isInitialized) datasetButton.alpha = 0.5f
                    flashButton.isEnabled = false; skeletonButton.isEnabled = false
                    if (::datasetButton.isInitialized) datasetButton.isEnabled = false
                    powerButton.background = circleButtonBg(0x66000000)
                }
            }
        }
        val status = if (isCameraEnabled) "ON" else "OFF"
        Toast.makeText(this, tr("Camera: $status", "Kamera: NAKA-$status"), Toast.LENGTH_SHORT).show()
    }

    private fun updateRecordHandChip(
        landmarks: List<List<NormalizedLandmark>>,
        handednesses: List<List<Category>>
    ) {
        if (!::recordHandChip.isInitialized) return
        val count = landmarks.size
        val textStr: String
        val colorInt: Int
        when {
            count == 0 -> {
                textStr = "No Hand"
                colorInt = 0xCCEF4444.toInt()
            }
            count == 1 -> {
                val category = handednesses.getOrNull(0)?.getOrNull(0)?.categoryName() ?: ""
                val handName = if (category.contains("Left", ignoreCase = true)) "Left Hand"
                else if (category.contains("Right", ignoreCase = true)) "Right Hand"
                else "Right Hand"
                textStr = handName
                colorInt = 0xCC22C55E.toInt()
            }
            else -> {
                textStr = "2 Hands"
                colorInt = 0xCC2B6BFF.toInt()
            }
        }
        recordHandChip.text = textStr
        (recordHandChip.background as? GradientDrawable)?.setColor(colorInt)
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
                timerButton.background = circleButtonBg(if (seconds > 0) 0xFF2B6BFF.toInt() else 0x66000000)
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
        faceFrames.clear()
        isSegmentCollecting = false
        activeSegment.clear()
        idleFrameCounter = 0
        missedFrameCounter = 0
        prevHandFrame = null
        rollingBuffer.clear()
        timerText.text = "00:00.000"
        timerText.visibility = View.VISIBLE
        startTime = System.currentTimeMillis()
        timerHandler.post(timerRunnable)
        updateRecordButtonUI()
    }

    private fun processCollectorClipRecording(
        handDetected: Boolean,
        landmarks: List<List<NormalizedLandmark>>,
        handednesses: List<List<Category>>
    ) {
        runOnUiThread {
            val handData = mutableListOf<Pair<List<Pair<Float, Float>>, String>>()
            for (i in landmarks.indices) {
                val points = landmarks[i].map { Pair(it.x(), it.y()) }
                val label = if (handednesses[i][0].categoryName() == "Left") "L" else "R"
                handData.add(Pair(points, label))
            }
            handOverlay.updateData(handData, lastImageWidth, lastImageHeight, lastRotationDegrees)
            if (::recordHandChip.isInitialized) updateRecordHandChip(landmarks, handednesses)
        }

        val now = SystemClock.elapsedRealtime()
        if (now < collectorCooldownUntil) return

        if (handDetected) {
            collectorLastHandTime = now
            val frameData = buildClipFrame(landmarks, handednesses)
            val movement = if (collectorPrevHandFrame != null) calculateCollectorMovement(collectorPrevHandFrame!!, frameData) else 0f
            collectorPrevHandFrame = frameData

            if (!isCollectorCollecting) {
                if (movement >= COLLECTOR_MOTION_START_SPEED) {
                    isCollectorCollecting = true
                    collectorFrames.clear()
                    collectorFrameTimes.clear()
                    collectorStillStartTime = 0L
                    collectorFrames.add(frameData)
                    collectorFrameTimes.add(now)
                    Log.i("COLLECTOR", "Clip start: movement=$movement")
                    runOnUiThread {
                        if (::recordHandChip.isInitialized) {
                            recordHandChip.text = "Recording: 1 frames"
                        }
                    }
                }
            } else {
                collectorFrames.add(frameData)
                collectorFrameTimes.add(now)
                runOnUiThread {
                    if (::recordHandChip.isInitialized) {
                        recordHandChip.text = "Recording: ${collectorFrames.size} frames"
                    }
                }

                if (movement < COLLECTOR_STILL_SPEED) {
                    if (collectorStillStartTime == 0L) {
                        collectorStillStartTime = now
                    } else if (now - collectorStillStartTime >= COLLECTOR_STILL_LIMIT_MS) {
                        Log.i("COLLECTOR", "Ending clip: hand still for 600ms")
                        saveCollectorClip("still")
                        return
                    }
                } else {
                    collectorStillStartTime = 0L
                }

                if (collectorFrames.size >= COLLECTOR_MAX_FRAMES) {
                    Log.i("COLLECTOR", "Ending clip: reached 60 frames")
                    saveCollectorClip("max_frames")
                    return
                }
            }
        } else {
            if (isCollectorCollecting) {
                if (now - collectorLastHandTime >= COLLECTOR_NO_HAND_LIMIT_MS) {
                    Log.i("COLLECTOR", "Ending clip: hand lost for 300ms")
                    saveCollectorClip("hand_lost")
                }
            }
        }
    }

    private fun saveCollectorClip(reason: String) {
        if (!isCollectorCollecting || collectorFrames.isEmpty()) {
            isCollectorCollecting = false
            collectorFrames.clear()
            collectorFrameTimes.clear()
            collectorPrevHandFrame = null
            return
        }

        isCollectorCollecting = false
        collectorPrevHandFrame = null
        val rawFrames = ArrayList(collectorFrames)
        val rawFrameTimes = ArrayList(collectorFrameTimes)
        collectorFrames.clear()
        collectorFrameTimes.clear()

        // Trim the frames captured after the hand went still (by timestamp, not an assumed frame rate)
        val stillFramesCount = if (reason == "still" && collectorStillStartTime != 0L) {
            rawFrameTimes.count { it >= collectorStillStartTime }.coerceIn(0, rawFrames.size - 1)
        } else 0
        val trimmedFrames = if (stillFramesCount > 0 && rawFrames.size > stillFramesCount) {
            rawFrames.subList(0, rawFrames.size - stillFramesCount)
        } else {
            rawFrames
        }

        val label = getSanitizedLabel()
        if (label.isEmpty()) {
            Log.e("COLLECTOR", "Clip skip: label input is empty")
            runOnUiThread {
                Toast.makeText(this, "Save failed: empty label", Toast.LENGTH_SHORT).show()
            }
            collectorCooldownUntil = SystemClock.elapsedRealtime() + COLLECTOR_COOLDOWN_MS
            return
        }

        if (trimmedFrames.isEmpty()) {
            Log.e("COLLECTOR", "Clip skip: no valid frames recorded for $label")
            collectorCooldownUntil = SystemClock.elapsedRealtime() + COLLECTOR_COOLDOWN_MS
            return
        }

        // A few frames stretched to 60 is junk training data (same minimum the translator uses)
        if (trimmedFrames.size < MIN_CLIP_FRAMES) {
            Log.e("COLLECTOR", "Clip skip for $label: too short (${trimmedFrames.size} < $MIN_CLIP_FRAMES frames, reason=$reason)")
            runOnUiThread {
                Toast.makeText(this, "Too short, sign again / Masyadong maikli, ulitin", Toast.LENGTH_SHORT).show()
            }
            collectorCooldownUntil = SystemClock.elapsedRealtime() + COLLECTOR_COOLDOWN_MS
            return
        }

        var finalFramesToSave = trimmedFrames

        if (isTwoHandsMode) {
            fun hasBothHands(frame: FloatArray): Boolean {
                val leftPresent = frame[84] != 0f || frame[85] != 0f
                val rightPresent = frame[86] != 0f || frame[87] != 0f
                return leftPresent && rightPresent
            }

            var start2H = 0
            while (start2H < trimmedFrames.size && !hasBothHands(trimmedFrames[start2H])) {
                start2H++
            }

            var end2H = trimmedFrames.size - 1
            while (end2H >= start2H && !hasBothHands(trimmedFrames[end2H])) {
                end2H--
            }

            if (start2H > end2H) {
                Log.e("COLLECTOR", "2H Clip skip for $label: no 2-hand frames found in ${trimmedFrames.size} raw frames")
                runOnUiThread {
                    Toast.makeText(this, "Need both hands / Kailangan ng dalawang kamay", Toast.LENGTH_SHORT).show()
                }
                collectorCooldownUntil = SystemClock.elapsedRealtime() + COLLECTOR_COOLDOWN_MS
                return
            }

            val trimmed2HFrames = trimmedFrames.subList(start2H, end2H + 1)
            val bothHandsCount = trimmed2HFrames.count { hasBothHands(it) }
            val bothRatio = bothHandsCount.toFloat() / trimmed2HFrames.size.toFloat()

            Log.i("COLLECTOR", "2H trim check for $label: rawFrames=${trimmedFrames.size}, trimmed2H=${trimmed2HFrames.size}, bothCount=$bothHandsCount, ratio=${(bothRatio * 100).toInt()}%")

            if (trimmed2HFrames.size < 15 || bothRatio < COLLECTOR_2H_MIN_BOTH_RATIO) {
                Log.e("COLLECTOR", "2H Clip skip for $label: ratio=${(bothRatio * 100).toInt()}% < ${(COLLECTOR_2H_MIN_BOTH_RATIO * 100).toInt()}% or frames=${trimmed2HFrames.size} < 15")
                runOnUiThread {
                    Toast.makeText(this, "Need both hands / Kailangan ng dalawang kamay", Toast.LENGTH_SHORT).show()
                }
                collectorCooldownUntil = SystemClock.elapsedRealtime() + COLLECTOR_COOLDOWN_MS
                return
            }

            finalFramesToSave = trimmed2HFrames
        }

        val resampled = resampleSegment(finalFramesToSave, RESAMPLED_FRAMES_COUNT)
        val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss_SSS", Locale.getDefault()).format(Date())
        val fileName = "${label}_clip_$timestamp.csv"

        try {
            val file = File(getExternalFilesDir(null), fileName)
            FileOutputStream(file).use { output ->
                resampled.forEach { frame -> output.write((frame.joinToString(",") + "\n").toByteArray()) }
            }
            lastSavedFiles = listOf(file)
            Log.i("COLLECTOR", "Clip saved: label=$label frames=${resampled.size} (raw=${trimmedFrames.size}, final=${finalFramesToSave.size}) file=$fileName reason=$reason ${clipNearSummary(finalFramesToSave)}")
            if (isTwoHandsMode) {
                showSaved2HNotification(label)
            } else {
                showSavedClipNotification(label)
            }
        } catch (e: Exception) {
            Log.e("COLLECTOR", "Clip save failed for $label: ${e.message}", e)
        } finally {
            collectorCooldownUntil = SystemClock.elapsedRealtime() + COLLECTOR_COOLDOWN_MS
        }
    }

    private fun calculateCollectorMovement(prev: FloatArray, curr: FloatArray): Float {
        var totalDist = 0f
        var count = 0

        val leftPrevPresent = prev.sliceArray(0..41).any { it != 0f }
        val leftCurrPresent = curr.sliceArray(0..41).any { it != 0f }
        if (leftPrevPresent && leftCurrPresent) {
            for (j in 0 until 21) {
                val dx = curr[j * 2] - prev[j * 2]
                val dy = curr[j * 2 + 1] - prev[j * 2 + 1]
                totalDist += Math.hypot(dx.toDouble(), dy.toDouble()).toFloat()
                count++
            }
        }

        val rightPrevPresent = prev.sliceArray(42..83).any { it != 0f }
        val rightCurrPresent = curr.sliceArray(42..83).any { it != 0f }
        if (rightPrevPresent && rightCurrPresent) {
            for (j in 0 until 21) {
                val dx = curr[42 + j * 2] - prev[42 + j * 2]
                val dy = curr[42 + j * 2 + 1] - prev[42 + j * 2 + 1]
                totalDist += Math.hypot(dx.toDouble(), dy.toDouble()).toFloat()
                count++
            }
        }

        return if (count > 0) totalDist / count else 0f
    }

    private fun stopActualRecording() {
        if (currentMode == "record" && isClipMode && isCollectorCollecting) {
            saveCollectorClip("recording_stopped")
        }
        isRecording = false
        isSegmentCollecting = false
        activeSegment.clear()
        idleFrameCounter = 0
        missedFrameCounter = 0
        prevHandFrame = null
        rollingBuffer.clear()
        isCollectorCollecting = false
        collectorFrames.clear()
        collectorFrameTimes.clear()
        collectorPrevHandFrame = null
        if (!isClipMode) {
            recordedFrames.clear()
        }
        timerText.visibility = View.GONE
        timerHandler.removeCallbacks(timerRunnable)
        saveRecordedData()
        updateRecordButtonUI()
    }

    private fun getSanitizedLabel(): String {
        if (!::labelInput.isInitialized) return ""
        val raw = labelInput.text.toString().trim()
        if (raw.isEmpty()) return ""
        return raw.uppercase(Locale.getDefault()).replace(" ", "").replace("_", "")
    }

    private fun saveStatic30FrameBatch(frames: List<List<Float>>) {
        val label = getSanitizedLabel()
        if (label.isEmpty()) {
            Log.e("MainActivity", "Static batch save failed: label input is empty")
            return
        }
        var date = Date()
        val sdf = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault())
        val externalDir = getExternalFilesDir(null)

        var file: File
        do {
            val timestamp = sdf.format(date)
            val fileName = "${label}_$timestamp.csv"
            file = File(externalDir, fileName)
            if (file.exists()) {
                date = Date(date.time + 1000L)
            }
        } while (file.exists())

        try {
            FileOutputStream(file).use { output ->
                frames.forEach { frame -> output.write((frame.joinToString(",") + "\n").toByteArray()) }
            }
            lastSavedFiles = listOf(file)
            Log.i("MainActivity", "Static batch saved successfully for $label: ${file.name}")
            if (isTwoHandsMode) {
                showSaved2HNotification(label)
            } else {
                showSavedStaticNotification(label)
            }
        } catch (e: Exception) {
            Log.e("MainActivity", "Static batch save failed for $label: ${e.message}", e)
        }
    }

    private fun saveRecordedData() {
        val label = getSanitizedLabel()
        if (label.isEmpty()) {
            Log.e("MainActivity", "Save failed: empty label input")
            recordedFrames.clear()
            faceFrames.clear()
            return
        }
        val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.getDefault()).format(Date())
        val savedNow = mutableListOf<File>()

        if (recordedFrames.isNotEmpty()) {
            if (isClipMode) {
                if (isTwoHandsMode) {
                    val twoHandFramesCount = recordedFrames.count { frame ->
                        (frame[84] != 0f || frame[85] != 0f) && (frame[86] != 0f || frame[87] != 0f)
                    }
                    if (twoHandFramesCount.toFloat() / recordedFrames.size.toFloat() < 0.80f) {
                        Log.e("MainActivity", "Clip save skipped for $label: <80% 2-hand ratio (${twoHandFramesCount}/${recordedFrames.size})")
                        Toast.makeText(this, "Skipped: <80% 2-hand frames", Toast.LENGTH_SHORT).show()
                        recordedFrames.clear()
                        return
                    }
                }
                try {
                    val resampled = resampleSegment(recordedFrames.map { it.toFloatArray() }, RESAMPLED_FRAMES_COUNT)
                    val fileName = "${label}_clip_$timestamp.csv"
                    val file = File(getExternalFilesDir(null), fileName)
                    FileOutputStream(file).use { output ->
                        resampled.forEach { frame -> output.write((frame.joinToString(",") + "\n").toByteArray()) }
                    }
                    savedNow.add(file)
                    lastSavedFiles = savedNow.toList()
                    Log.i("MainActivity", "Clip saved successfully for $label: $fileName (${resampled.size}x$CLIP_FRAME_SIZE)")
                    if (isTwoHandsMode) {
                        showSaved2HNotification(label)
                    } else {
                        showSavedClipNotification(label)
                    }
                } catch (e: Exception) {
                    Log.e("MainActivity", "Clip save failed for $label: ${e.message}", e)
                } finally {
                    recordedFrames.clear()
                }
            } else {
                try {
                    val fileName = "${label}_$timestamp.csv"
                    val file = File(getExternalFilesDir(null), fileName)
                    FileOutputStream(file).use { output ->
                        recordedFrames.forEach { frame -> output.write((frame.joinToString(",") + "\n").toByteArray()) }
                    }
                    savedNow.add(file)
                    lastSavedFiles = savedNow.toList()
                    Log.i("MainActivity", "Static data saved successfully for $label: $fileName (${recordedFrames.size} frames)")
                    if (isTwoHandsMode) {
                        showSaved2HNotification(label)
                    } else {
                        showSavedStaticNotification(label)
                    }
                } catch (e: Exception) {
                    Log.e("MainActivity", "Static save failed for $label: ${e.message}", e)
                } finally {
                    recordedFrames.clear()
                }
            }
        }

        if (faceFrames.isNotEmpty()) {
            try {
                val faceFileName = "${label}_face_$timestamp.csv"
                val faceFile = File(getExternalFilesDir(null), faceFileName)
                FileOutputStream(faceFile).use { output ->
                    faceFrames.forEach { frame -> output.write((frame.joinToString(",") + "\n").toByteArray()) }
                }
                savedNow.add(faceFile)
                lastSavedFiles = savedNow.toList()
                Log.i("MainActivity", "Face data saved successfully for $label: $faceFileName")
                showSavedFaceNotification(label)
            } catch (e: Exception) {
                Log.e("MainActivity", "Face save failed for $label: ${e.message}", e)
            } finally {
                faceFrames.clear()
            }
        }
    }

    // Round side-button background: blue when active, dark navy glass when not, thin white ring
    private fun circleButtonBg(color: Int): GradientDrawable {
        val active = color != 0x66000000
        val dp = resources.displayMetrics.density
        return GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(if (active) 0xFF2B6BFF.toInt() else 0x990F172A.toInt())
            setStroke((1.5f * dp).toInt(), if (active) 0xB3FFFFFF.toInt() else 0x55FFFFFF)
        }
    }

    // Round collector button: icon on top, short label under it
    private fun setIconLabel(button: TextView, iconName: String) {
        val dm = resources.displayMetrics
        button.textSize = 10f
        val iconId = resources.getIdentifier(iconName, "drawable", packageName)
        if (iconId != 0) button.setCompoundDrawablesWithIntrinsicBounds(0, iconId, 0, 0)
        button.compoundDrawablePadding = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 1f, dm).toInt()
        // A top icon is drawn at the top padding edge, so pad it down to sit in the circle's middle
        button.setPadding(0, TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 10f, dm).toInt(),
            0, TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 4f, dm).toInt())
    }

    private fun statusBarHeightPx(): Int {
        val id = resources.getIdentifier("status_bar_height", "dimen", "android")
        return if (id > 0) resources.getDimensionPixelSize(id) else 0
    }

    private fun updateRecordButtonUI() {
        if (!::recordButton.isInitialized) return
        val ring = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 6f, resources.displayMetrics).toInt()
        recordButton.background = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            if (isRecording) {
                setColor(0xFFB91C1C.toInt())
                setStroke(ring, 0xFFEF4444.toInt())
            } else {
                setColor(0xFFEF4444.toInt())
                setStroke(ring, Color.WHITE)
            }
        }
        recordButton.elevation = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 6f, resources.displayMetrics)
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
        val bitmap = imageProxy.toBitmap()
        val timestampMs = System.currentTimeMillis()
        detector?.detectLiveStream(bitmap, timestampMs)
        faceFrameCount++
        if (faceFrameCount % 3L == 0L) {
            val faceBitmap = if (newRotation != 0) {
                android.graphics.Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, android.graphics.Matrix().apply { postRotate(newRotation.toFloat()) }, true)
            } else {
                bitmap
            }
            faceExpressionHelper?.detect(faceBitmap, timestampMs)
        }
        imageProxy.close()
    }

    private fun loadModelFile(assetFileName: String): MappedByteBuffer {
        val fileDescriptor = assets.openFd(assetFileName)
        val inputStream = FileInputStream(fileDescriptor.fileDescriptor)
        val fileChannel = inputStream.channel
        val startOffset = fileDescriptor.startOffset
        val declaredLength = fileDescriptor.declaredLength
        return fileChannel.map(FileChannel.MapMode.READ_ONLY, startOffset, declaredLength)
    }

    private fun initClipModel() {
        try {
            val modelBuffer = loadModelFile("clip_model.tflite")
            clipInterpreter = Interpreter(modelBuffer)
            clipLabels = assets.open("clip_labels.txt").bufferedReader(Charsets.UTF_8).useLines { lines ->
                lines.map { it.trim() }.filter { it.isNotEmpty() }.toList()
            }

            val inputShape = clipInterpreter?.getInputTensor(0)?.shape()
            val outputShape = clipInterpreter?.getOutputTensor(0)?.shape()

            Log.i("CLIP", "Input shape: ${inputShape?.contentToString()}")
            Log.i("CLIP", "Output shape: ${outputShape?.contentToString()}")
            Log.i("CLIP", "Labels: $clipLabels")
        } catch (e: Exception) {
            Log.e("CLIP", "Error loading CLIP model or labels: ${e.message}", e)
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        stopVideoImport()
        cameraExecutor.shutdown()
        detector?.close()
        signClassifier?.close()
        faceExpressionHelper?.close()
        clipInterpreter?.close()
    }

    class HandOverlayView(context: Context) : View(context) {
        private var handData: List<Pair<List<Pair<Float, Float>>, String>> = emptyList()
        private var imageWidth = 0; private var imageHeight = 0; private var rotationDegrees = 0
        var isFrontCamera = true
        var isSkeletonVisible = true

        private var faceLandmarks: List<Double> = emptyList()
        private var faceLabel: String = "None"

        private data class TrailPoint(val x: Float, val y: Float, val ms: Long)

        private val tips = listOf(4, 8, 12, 16, 20)
        private val trailMs = 1000L
        private val historyLength = 18

        private val trailHistory = mutableMapOf<Int, MutableMap<Int, MutableList<TrailPoint>>>()

        private val dotCorePaint = Paint().apply { color = Color.WHITE; style = Paint.Style.FILL; isAntiAlias = true }
        private val dotGlowPaint = Paint().apply {
            color = Color.argb(102, 255, 240, 245)
            style = Paint.Style.FILL
            isAntiAlias = true
            maskFilter = BlurMaskFilter(4f, BlurMaskFilter.Blur.NORMAL)
        }
        private val linePaint = Paint().apply {
            color = Color.argb(153, 255, 255, 255)
            style = Paint.Style.STROKE
            strokeWidth = 1f
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
            isAntiAlias = true
        }
        private val textPaint = Paint().apply { color = Color.YELLOW; textSize = 48f; isAntiAlias = true; textAlign = Paint.Align.CENTER; typeface = Typeface.DEFAULT_BOLD }
        private val trailPaint = Paint().apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
            isAntiAlias = true
        }

        private val faceDotPaint = Paint().apply {
            color = Color.WHITE
            style = Paint.Style.FILL
            isAntiAlias = true
        }
        private val faceBoxPaint = Paint().apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeWidth = 1f
            isAntiAlias = true
        }
        private val faceTagTextPaint = Paint().apply {
            color = Color.WHITE
            textSize = 28f
            isAntiAlias = true
            typeface = Typeface.DEFAULT_BOLD
        }
        private val faceTagBgPaint = Paint().apply {
            color = Color.argb(180, 0, 0, 0)
            style = Paint.Style.FILL
            isAntiAlias = true
        }

        private val connections = listOf(
            Pair(0, 1), Pair(1, 2), Pair(2, 3), Pair(3, 4), // Thumb
            Pair(0, 5), Pair(5, 6), Pair(6, 7), Pair(7, 8), // Index
            Pair(0, 9), Pair(9, 10), Pair(10, 11), Pair(11, 12), // Middle
            Pair(0, 13), Pair(13, 14), Pair(14, 15), Pair(15, 16), // Ring
            Pair(0, 17), Pair(17, 18), Pair(18, 19), Pair(19, 20), // Pinky
            Pair(5, 9), Pair(9, 13), Pair(13, 17) // Palm
        )

        fun updateData(newData: List<Pair<List<Pair<Float, Float>>, String>>, imgWidth: Int, imgHeight: Int, rotation: Int) {
            handData = newData
            imageWidth = imgWidth
            imageHeight = imgHeight
            rotationDegrees = rotation
            if (!isSkeletonVisible || handData.isEmpty()) {
                trailHistory.clear()
            }
            invalidate()
        }

        fun updateFaceData(landmarks: List<Double>, label: String, imgWidth: Int = 0, imgHeight: Int = 0, rotation: Int = 0) {
            faceLandmarks = landmarks
            faceLabel = label
            if (imgWidth > 0 && imgHeight > 0) {
                imageWidth = imgWidth
                imageHeight = imgHeight
                rotationDegrees = rotation
            }
            invalidate()
        }

        override fun onDraw(canvas: Canvas) {
            super.onDraw(canvas)
            if (!isSkeletonVisible || imageWidth == 0 || imageHeight == 0) return

            val scale = Math.max(
                width.toFloat() / (if (rotationDegrees % 180 != 0) imageHeight else imageWidth),
                height.toFloat() / (if (rotationDegrees % 180 != 0) imageWidth else imageHeight)
            )
            val sW = (if (rotationDegrees % 180 != 0) imageHeight else imageWidth) * scale
            val sH = (if (rotationDegrees % 180 != 0) imageWidth else imageHeight) * scale
            val oX = (width - sW) / 2f
            val oY = (height - sH) / 2f

            val nowMs = System.currentTimeMillis()

            val allPixelPoints = mutableListOf<List<Pair<Float, Float>>>()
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
                allPixelPoints.add(pixelPoints)
            }

            for (h in 0 until 2) {
                if (h < allPixelPoints.size && allPixelPoints[h].size == 21) {
                    val pixelPoints = allPixelPoints[h]
                    val handMap = trailHistory.getOrPut(h) { mutableMapOf() }
                    for (tipIdx in tips) {
                        val list = handMap.getOrPut(tipIdx) { mutableListOf() }
                        val tipPt = pixelPoints[tipIdx]
                        list.add(TrailPoint(tipPt.first, tipPt.second, nowMs))

                        list.removeAll { nowMs - it.ms > trailMs }
                        while (list.size > historyLength) {
                            list.removeAt(0)
                        }
                    }
                } else {
                    trailHistory.remove(h)
                }
            }

            // 1. Draw fingertip trails
            for (h in 0 until 2) {
                val handMap = trailHistory[h] ?: continue
                for (tipIdx in tips) {
                    val pts = handMap[tipIdx] ?: continue
                    val valid = pts.filter { nowMs - it.ms <= trailMs }
                    val n = valid.size
                    if (n < 2) continue

                    if (n == 2) {
                        val age = ((nowMs - valid[1].ms).toFloat() / trailMs).coerceIn(0f, 1f)
                        val alpha = Math.pow((1.0 - age), 1.5).toFloat()
                        if (alpha >= 0.03f) {
                            val strokeW = 1.0f + 3.0f * (1.0f - age)
                            trailPaint.strokeWidth = strokeW
                            val alphaInt = (alpha.coerceIn(0f, 1f) * 255).toInt()
                            trailPaint.color = Color.argb(alphaInt, 255, 255, 255)

                            canvas.drawLine(valid[0].x, valid[0].y, valid[1].x, valid[1].y, trailPaint)
                        }
                    } else {
                        val midX = FloatArray(n - 1)
                        val midY = FloatArray(n - 1)
                        for (i in 0 until n - 1) {
                            midX[i] = (valid[i].x + valid[i + 1].x) / 2f
                            midY[i] = (valid[i].y + valid[i + 1].y) / 2f
                        }

                        val numSegments = n - 1
                        for (k in 0 until numSegments) {
                            val segTime = valid[k + 1].ms
                            val age = ((nowMs - segTime).toFloat() / trailMs).coerceIn(0f, 1f)
                            val alpha = Math.pow((1.0 - age.toDouble()), 1.5).toFloat()
                            if (alpha < 0.03f) continue

                            val strokeW = 1.0f + 2.5f * (1.0f - age)
                            trailPaint.strokeWidth = strokeW
                            val alphaInt = (alpha.coerceIn(0f, 1f) * 255).toInt()
                            trailPaint.color = Color.argb(alphaInt, 255, 255, 255)

                            val path = Path()
                            if (k == 0) {
                                path.moveTo(valid[0].x, valid[0].y)
                                path.lineTo(midX[0], midY[0])
                            } else if (k == numSegments - 1) {
                                path.moveTo(midX[k - 1], midY[k - 1])
                                path.lineTo(valid[n - 1].x, valid[n - 1].y)
                            } else {
                                path.moveTo(midX[k - 1], midY[k - 1])
                                path.quadTo(valid[k].x, valid[k].y, midX[k], midY[k])
                            }
                            canvas.drawPath(path, trailPaint)
                        }
                    }

                    // Draw starry dots along trail
                    for (i in 0 until n) {
                        val age = ((nowMs - valid[i].ms).toFloat() / trailMs).coerceIn(0f, 1f)
                        val alpha = Math.pow((1.0 - age.toDouble()), 1.5).toFloat()
                        if (alpha < 0.03f) continue

                        val glowAlpha = (0.4f * alpha).coerceIn(0f, 1f)
                        val coreAlpha = alpha.coerceIn(0f, 1f)

                        val trailGlowPaint = Paint().apply {
                            color = Color.argb((glowAlpha * 255).toInt(), 255, 240, 245)
                            style = Paint.Style.FILL
                            isAntiAlias = true
                            maskFilter = BlurMaskFilter(4f, BlurMaskFilter.Blur.NORMAL)
                        }

                        val trailCorePaint = Paint().apply {
                            color = Color.argb((coreAlpha * 255).toInt(), 255, 255, 255)
                            style = Paint.Style.FILL
                            isAntiAlias = true
                        }

                        val glowR = 6f * (1f - 0.4f * age)
                        val coreR = 3f * (1f - 0.4f * age)

                        canvas.drawCircle(valid[i].x, valid[i].y, glowR, trailGlowPaint)
                        canvas.drawCircle(valid[i].x, valid[i].y, coreR, trailCorePaint)
                    }
                }
            }

            // 2. Draw skeleton lines, joint dots, and labels
            for (i in handData.indices) {
                val hand = handData[i]
                val pixelPoints = allPixelPoints[i]
                for (conn in connections) {
                    if (conn.first < pixelPoints.size && conn.second < pixelPoints.size) {
                        canvas.drawLine(
                            pixelPoints[conn.first].first, pixelPoints[conn.first].second,
                            pixelPoints[conn.second].first, pixelPoints[conn.second].second,
                            linePaint
                        )
                    }
                }
                for (idx in pixelPoints.indices) {
                    val point = pixelPoints[idx]
                    val isTip = tips.contains(idx)
                    val glowR = if (isTip) 7f else 6f
                    val coreR = if (isTip) 3.5f else 2.5f
                    canvas.drawCircle(point.first, point.second, glowR, dotGlowPaint)
                    canvas.drawCircle(point.first, point.second, coreR, dotCorePaint)
                }
                canvas.drawText(hand.second, pixelPoints[0].first, pixelPoints[0].second + 60f, textPaint)
            }

            // 3. Draw face landmarks, bounding box, and label tag
            if (faceLandmarks.isNotEmpty() && faceLabel != "None") {
                var minX = Float.MAX_VALUE
                var minY = Float.MAX_VALUE
                var maxX = -Float.MAX_VALUE
                var maxY = -Float.MAX_VALUE

                for (i in faceLandmarks.indices step 2) {
                    val rawX = faceLandmarks[i].toFloat()
                    val rawY = faceLandmarks[i + 1].toFloat()
                    val finalX = if (isFrontCamera) (1.0f - rawX) else rawX
                    val px = finalX * sW + oX
                    val py = rawY * sH + oY

                    canvas.drawCircle(px, py, 1.0f, faceDotPaint)

                    if (px < minX) minX = px
                    if (px > maxX) maxX = px
                    if (py < minY) minY = py
                    if (py > maxY) maxY = py
                }

                canvas.drawRect(minX, minY, maxX, maxY, faceBoxPaint)

                val paddingX = 8f
                val paddingY = 4f
                val textWidth = faceTagTextPaint.measureText(faceLabel)
                val fontMetrics = faceTagTextPaint.fontMetrics
                val textHeight = fontMetrics.descent - fontMetrics.ascent

                val tagWidth = textWidth + paddingX * 2
                val tagHeight = textHeight + paddingY * 2

                var tagRight = maxX
                var tagLeft = maxX - tagWidth
                var tagBottom = minY
                var tagTop = minY - tagHeight

                if (tagTop < 0f) {
                    tagTop = minY
                    tagBottom = minY + tagHeight
                }
                if (tagLeft < 0f) {
                    tagLeft = 0f
                    tagRight = tagWidth
                }

                val tagRect = RectF(tagLeft, tagTop, tagRight, tagBottom)
                canvas.drawRoundRect(tagRect, 6f, 6f, faceTagBgPaint)

                val textX = tagLeft + paddingX
                val textY = tagTop + paddingY - fontMetrics.ascent
                canvas.drawText(faceLabel, textX, textY, faceTagTextPaint)
            }
        }
    }
}
