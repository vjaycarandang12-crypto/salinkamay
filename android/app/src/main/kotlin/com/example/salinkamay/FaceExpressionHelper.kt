package com.example.salinkamay

import android.content.Context
import android.graphics.Bitmap
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarker
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarkerResult
import java.util.ArrayDeque
import java.util.concurrent.atomic.AtomicBoolean

private const val QUESTION_BROW_UP = 0.35f
private const val HAPPY_SMILE = 0.25f
private const val NEGATIVE_BROW_DOWN = 0.15f

class FaceExpressionHelper(
    private val context: Context,
    private val onResults: ((FaceLandmarkerResult) -> Unit)? = null
) {

    private var faceLandmarker: FaceLandmarker? = null
    private val recentLabels = ArrayDeque<String>()
    private val isBusy = AtomicBoolean(false)
    @Volatile private var lastDetectTimeMs = 0L

    var currentLabel: String = "None"
        private set

    var currentLandmarks: List<Double> = emptyList()
        private set

    var currentBlendshapes: FloatArray = FloatArray(0)
        private set

    var isInitialized: Boolean = false
        private set

    init {
        setupFaceLandmarker()
    }

    private fun setupFaceLandmarker() {
        val baseOptionsBuilder = BaseOptions.builder()
            .setModelAssetPath("face_landmarker.task")

        try {
            baseOptionsBuilder.setDelegate(Delegate.GPU)
        } catch (e: Exception) {
            Log.w("FaceExpressionHelper", "GPU delegate unavailable, falling back to CPU", e)
            baseOptionsBuilder.setDelegate(Delegate.CPU)
        }

        val optionsBuilder = FaceLandmarker.FaceLandmarkerOptions.builder()
            .setBaseOptions(baseOptionsBuilder.build())
            .setNumFaces(1)
            .setOutputFaceBlendshapes(true)
            .setRunningMode(RunningMode.LIVE_STREAM)
            .setResultListener { result, _ ->
                isBusy.set(false)
                logBlendshapes(result)
                onResults?.invoke(result)
            }
            .setErrorListener { error ->
                isBusy.set(false)
                Log.e("FaceExpressionHelper", "FaceLandmarker error: ${error.message}")
            }

        try {
            faceLandmarker = FaceLandmarker.createFromOptions(context, optionsBuilder.build())
            isInitialized = true
            Log.i("FaceExpressionHelper", "FaceLandmarker initialized successfully.")
        } catch (e: Exception) {
            Log.w("FaceExpressionHelper", "FaceLandmarker failed with GPU delegate, retrying with CPU", e)
            try {
                baseOptionsBuilder.setDelegate(Delegate.CPU)
                optionsBuilder.setBaseOptions(baseOptionsBuilder.build())
                faceLandmarker = FaceLandmarker.createFromOptions(context, optionsBuilder.build())
                isInitialized = true
                Log.i("FaceExpressionHelper", "FaceLandmarker initialized successfully with CPU.")
            } catch (e2: Exception) {
                isInitialized = false
                Log.e(
                    "FaceExpressionHelper",
                    "Face Landmarker failed to initialize: ${e2.message}. Ensure 'face_landmarker.task' is present in assets/",
                    e2
                )
            }
        }
    }

    private fun logBlendshapes(result: FaceLandmarkerResult) {
        val faceLandmarksList = result.faceLandmarks()
        val blendshapesOptional = result.faceBlendshapes()

        if (faceLandmarksList.isNotEmpty()) {
            val firstFaceLandmarks = faceLandmarksList[0]
            val flatLandmarks = ArrayList<Double>(firstFaceLandmarks.size * 2)
            for (lm in firstFaceLandmarks) {
                flatLandmarks.add(lm.x().toDouble())
                flatLandmarks.add(lm.y().toDouble())
            }
            currentLandmarks = flatLandmarks

            var detectedLabel = "Neutral"

            if (blendshapesOptional.isPresent && blendshapesOptional.get().isNotEmpty()) {
                val blendshapesList = blendshapesOptional.get()
                val firstFaceBlendshapes = blendshapesList[0]
                val blendshapesMap = firstFaceBlendshapes.associateBy({ it.categoryName() }, { it.score() })

                val scores = FloatArray(52)
                firstFaceBlendshapes.forEach { category ->
                    val idx = category.index()
                    if (idx in 0 until 52) {
                        scores[idx] = category.score()
                    }
                }
                currentBlendshapes = scores

                val browInnerUp = blendshapesMap["browInnerUp"] ?: 0f
                val browDownLeft = blendshapesMap["browDownLeft"] ?: 0f
                val browDownRight = blendshapesMap["browDownRight"] ?: 0f
                val jawOpen = blendshapesMap["jawOpen"] ?: 0f
                val mouthSmileLeft = blendshapesMap["mouthSmileLeft"] ?: 0f
                val mouthSmileRight = blendshapesMap["mouthSmileRight"] ?: 0f

                val avgBrowDown = (browDownLeft + browDownRight) / 2f
                val maxSmile = maxOf(mouthSmileLeft, mouthSmileRight)

                detectedLabel = when {
                    browInnerUp > QUESTION_BROW_UP -> "Questioning"
                    maxSmile > HAPPY_SMILE -> "Happy"
                    avgBrowDown > NEGATIVE_BROW_DOWN -> "Negative"
                    browDownLeft > 0.12f && browDownRight > 0.12f && maxSmile < 0.1f -> "Negative"
                    else -> "Neutral"
                }

                Log.d(
                    "FaceExpr",
                    "browInnerUp: $browInnerUp, browDownLeft: $browDownLeft, browDownRight: $browDownRight, jawOpen: $jawOpen, smileLeft: $mouthSmileLeft, smileRight: $mouthSmileRight => $detectedLabel"
                )
            } else {
                currentBlendshapes = FloatArray(0)
            }

            recentLabels.addLast(detectedLabel)
            if (recentLabels.size > 5) {
                recentLabels.removeFirst()
            }

            val smoothedLabel = recentLabels.groupingBy { it }
                .eachCount()
                .maxByOrNull { it.value }?.key ?: detectedLabel

            currentLabel = smoothedLabel
        } else {
            recentLabels.clear()
            currentLabel = "None"
            currentLandmarks = emptyList()
            currentBlendshapes = FloatArray(0)
        }
    }

    fun detect(bitmap: Bitmap, timestampMs: Long) {
        if (!isInitialized || faceLandmarker == null) return
        val now = System.currentTimeMillis()
        if (isBusy.get() && (now - lastDetectTimeMs > 1000)) {
            isBusy.set(false)
        }
        if (!isBusy.compareAndSet(false, true)) {
            return
        }
        lastDetectTimeMs = now
        try {
            val mpImage = BitmapImageBuilder(bitmap).build()
            faceLandmarker?.detectAsync(mpImage, timestampMs)
        } catch (e: Exception) {
            isBusy.set(false)
            Log.e("FaceExpressionHelper", "Error running face detection: ${e.message}")
        }
    }

    fun close() {
        try {
            faceLandmarker?.close()
        } catch (e: Exception) {
            Log.e("FaceExpressionHelper", "Error closing FaceLandmarker: ${e.message}")
        }
        faceLandmarker = null
        isInitialized = false
    }
}
