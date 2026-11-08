package com.example.salinkamay

import android.content.Context
import android.graphics.Bitmap
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult

class HandLandmarkDetector(
    private val context: Context,
    private val onResults: (HandLandmarkerResult) -> Unit
) {

    private var handLandmarker: HandLandmarker? = null

    init {
        setupHandLandmarker()
    }

    private fun setupHandLandmarker() {
        val baseOptions = BaseOptions.builder()
            .setModelAssetPath("hand_landmarker.task")
            .build()

        val options = HandLandmarker.HandLandmarkerOptions.builder()
            .setBaseOptions(baseOptions)
            .setMinHandDetectionConfidence(0.5f)
            .setNumHands(2)
            .setRunningMode(RunningMode.LIVE_STREAM)
            .setResultListener { result, _ ->
                logResults(result)
                onResults(result)
            }
            .build()

        try {
            handLandmarker = HandLandmarker.createFromOptions(context, options)
        } catch (e: Exception) {
            Log.e("HandDetector", "Hand Landmarker failed to initialize: ${e.message}")
        }
    }

    fun detectLiveStream(bitmap: Bitmap, frameTime: Long) {
        val mpImage = BitmapImageBuilder(bitmap).build()
        handLandmarker?.detectAsync(mpImage, frameTime)
    }

    private fun logResults(result: HandLandmarkerResult) {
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
