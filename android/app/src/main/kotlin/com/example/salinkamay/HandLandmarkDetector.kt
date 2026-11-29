package com.example.salinkamay

import android.content.Context
import android.graphics.Bitmap
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult

// Per-frame hand/face logs (very noisy). Set to true only when debugging landmarks.
internal const val VERBOSE_FRAME_LOGS = false

class HandLandmarkDetector(
    private val context: Context,
    private val onResults: (HandLandmarkerResult) -> Unit
) {

    private var handLandmarker: HandLandmarker? = null

    init {
        setupHandLandmarker()
    }

    private fun setupHandLandmarker() {
        val baseOptionsBuilder = BaseOptions.builder()
            .setModelAssetPath("hand_landmarker.task")

        try {
            baseOptionsBuilder.setDelegate(Delegate.GPU)
        } catch (e: Exception) {
            Log.w("HandDetector", "GPU delegate unavailable, using CPU", e)
            baseOptionsBuilder.setDelegate(Delegate.CPU)
        }

        val optionsBuilder = HandLandmarker.HandLandmarkerOptions.builder()
            .setBaseOptions(baseOptionsBuilder.build())
            .setMinHandDetectionConfidence(0.5f)
            .setMinHandPresenceConfidence(0.5f)
            .setMinTrackingConfidence(0.5f)
            .setNumHands(2)
            .setRunningMode(RunningMode.LIVE_STREAM)
            .setResultListener { result, _ ->
                logResults(result)
                onResults(result)
            }

        try {
            handLandmarker = HandLandmarker.createFromOptions(context, optionsBuilder.build())
        } catch (e: Exception) {
            Log.w("HandDetector", "Hand Landmarker GPU failed, retrying with CPU", e)
            try {
                baseOptionsBuilder.setDelegate(Delegate.CPU)
                optionsBuilder.setBaseOptions(baseOptionsBuilder.build())
                handLandmarker = HandLandmarker.createFromOptions(context, optionsBuilder.build())
            } catch (e2: Exception) {
                Log.e("HandDetector", "Hand Landmarker failed to initialize: ${e2.message}")
            }
        }
    }

    fun detectLiveStream(bitmap: Bitmap, frameTime: Long) {
        val mpImage = BitmapImageBuilder(bitmap).build()
        handLandmarker?.detectAsync(mpImage, frameTime)
    }

    private fun logResults(result: HandLandmarkerResult) {
        if (!VERBOSE_FRAME_LOGS) return
        if (result.landmarks().isEmpty()) {
            Log.d("HandDetector", "No hands detected.")
        } else {
            result.landmarks().forEachIndexed { handIndex, landmarks ->
                Log.d("HandDetector", "--- Hand #$handIndex detected ---")
                landmarks.forEachIndexed { index, landmark ->
                    Log.d("HandDetector", "Landmark [$index]: x=${landmark.x()}, y=${landmark.y()}")
                }
            }
        }
    }

    fun close() {
        handLandmarker?.close()
    }
}
