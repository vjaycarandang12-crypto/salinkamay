package com.example.salinkamay

import android.content.Context
import android.util.Log
import org.json.JSONObject
import org.tensorflow.lite.Interpreter
import java.io.FileInputStream
import java.nio.MappedByteBuffer
import java.nio.channels.FileChannel

class SignClassifier(context: Context) {
    private val interpreter: Interpreter
    private val labelMap: Map<Int, String>
    private val numClasses: Int

    init {
        // Load the TFLite model from assets
        interpreter = Interpreter(loadModelFile(context, "letter_model.tflite"))

        // Load and parse the label map from assets
        labelMap = loadLabelMap(context, "label_map.json")

        // Dynamically get the output tensor class count (fallback to labelMap size)
        val shape = interpreter.getOutputTensor(0).shape()
        numClasses = if (shape.size > 1 && shape[1] > 0) shape[1] else labelMap.size
        Log.d("SignClassifier", "Initialized with numClasses = $numClasses, labelMap size = ${labelMap.size}")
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

    private fun loadLabelMap(context: Context, labelPath: String): Map<Int, String> {
        val jsonString = context.assets.open(labelPath).bufferedReader().use { it.readText() }
        val jsonObject = JSONObject(jsonString)
        val map = mutableMapOf<Int, String>()
        jsonObject.keys().forEach { key ->
            map[key.toInt()] = jsonObject.getString(key)
        }
        return map
    }

    fun classify(landmarks: FloatArray): Pair<String, Float>? {
        if (landmarks.size != 84) {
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

            val letter = labelMap[maxIndex] ?: return null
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