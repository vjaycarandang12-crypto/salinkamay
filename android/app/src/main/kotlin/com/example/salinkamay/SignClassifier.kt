package com.example.salinkamay

import android.content.Context
import android.util.Log
import org.tensorflow.lite.Interpreter
import java.io.FileInputStream
import java.nio.MappedByteBuffer
import java.nio.channels.FileChannel

class SignClassifier(context: Context) {
    private val interpreter: Interpreter
    private val labels: List<String>
    private val numClasses: Int

    init {
        // Load the TFLite model from assets
        interpreter = Interpreter(loadModelFile(context, "static_model.tflite"))

        // Load and parse labels from labels.txt in assets
        labels = loadLabels(context, "labels.txt")

        // Dynamically get the output tensor class count (fallback to labels size)
        val shape = interpreter.getOutputTensor(0).shape()
        numClasses = if (shape.size > 1 && shape[1] > 0) shape[1] else labels.size
        Log.d("SignClassifier", "Initialized with numClasses = $numClasses, labels count = ${labels.size}")
    }

    @Throws(Exception::class)
    private fun loadModelFile(context: Context, modelPath: String): MappedByteBuffer {
        val fileDescriptor = context.assets.openFd(modelPath)
        val inputStream = FileInputStream(fileDescriptor.fileDescriptor)
        val fileChannel = inputStream.channel
        val startOffset = fileDescriptor.startOffset
        val declaredLength = fileDescriptor.declaredLength
        return fileChannel.map(FileChannel.MapMode.READ_ONLY, startOffset, declaredLength)
    }

    private fun loadLabels(context: Context, labelPath: String): List<String> {
        return context.assets.open(labelPath).bufferedReader().useLines { lines ->
            lines.map { it.trim() }.filter { it.isNotEmpty() }.toList()
        }
    }

    fun classify(landmarks: FloatArray): Pair<String, Float>? {
        if (landmarks.size != 84) {
            return null
        }

        // Skip all-zero frames (no hand)
        var isAllZero = true
        for (v in landmarks) {
            if (v != 0f) {
                isAllZero = false
                break
            }
        }
        if (isAllZero) {
            return null
        }

        return try {
            val input = arrayOf(landmarks)
            val output = Array(1) { FloatArray(numClasses) }

            interpreter.run(input, output)

            val results = output[0]
            var maxIndex = 0
            var maxConfidence = -1.0f

            results.forEachIndexed { index, confidence ->
                if (confidence > maxConfidence) {
                    maxConfidence = confidence
                    maxIndex = index
                }
            }

            val letter = labels.getOrNull(maxIndex) ?: return null
            Pair(letter, maxConfidence)
        } catch (e: Exception) {
            Log.e("SignClassifier", "Error running classification: ${e.message}", e)
            null
        }
    }

    fun close() {
        try {
            interpreter.close()
        } catch (e: Exception) {
            Log.e("SignClassifier", "Error closing interpreter: ${e.message}", e)
        }
    }
}
