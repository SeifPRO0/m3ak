package com.m3ak.m3ak

import android.graphics.Bitmap
import android.graphics.Matrix
import android.os.SystemClock
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker.HandLandmarkerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val CHANNEL = "mediapipe_hand"
    private var handLandmarker: HandLandmarker? = null
    private val backgroundExecutor = Executors.newSingleThreadExecutor()
    private var argbArray: IntArray? = null
    private var lastTimestampMs = 0L
    private var initError: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        setupMediaPipe()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkStatus" -> {
                    if (handLandmarker != null) {
                        result.success("READY")
                    } else {
                        result.success(initError ?: "NOT_INITIALIZED")
                    }
                }
                "detectHand" -> {
                    if (handLandmarker == null) {
                        setupMediaPipe()
                    }
                    if (handLandmarker == null) {
                        result.error("NOT_INITIALIZED", initError ?: "MediaPipe failed to initialize", null)
                        return@setMethodCallHandler
                    }

                    val planes = call.argument<List<ByteArray>>("planes")
                    val width = call.argument<Int>("width") ?: 0
                    val height = call.argument<Int>("height") ?: 0
                    val isFrontCamera = call.argument<Boolean>("isFrontCamera") ?: true

                    if (planes != null && planes.isNotEmpty() && width > 0 && height > 0) {
                        backgroundExecutor.execute {
                            try {
                                val landmarks = processImage(planes, width, height, isFrontCamera)
                                runOnUiThread { result.success(landmarks) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PROCESS_ERROR", e.message, null) }
                            }
                        }
                    } else {
                        result.error("INVALID", "No image planes data", null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun setupMediaPipe() {
        try {
            // Find where hand_landmarker.task exists
            val modelFile = getOrCopyModelFile()
            Log.d("HandScanner", "Using model file: ${modelFile.absolutePath} (size: ${modelFile.length()} bytes)")

            val baseOptions = BaseOptions.builder()
                .setModelAssetPath(modelFile.absolutePath)
                .setDelegate(Delegate.CPU)
                .build()

            val options = HandLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setMinHandDetectionConfidence(0.15f)
                .setMinTrackingConfidence(0.15f)
                .setNumHands(2) // Enable detection of up to two hands
                .setRunningMode(RunningMode.VIDEO)
                .build()

            handLandmarker = HandLandmarker.createFromOptions(context, options)
            initError = null
            Log.d("HandScanner", "✅ MediaPipe HandLandmarker Initialized Successfully")
        } catch (e: Exception) {
            initError = "خطأ تهيئة MediaPipe: ${e.message}"
            Log.e("HandScanner", "❌ Setup Error: ${e.message}", e)
        }
    }

    // Ensures the task model file is available as a real file on disk
    private fun getOrCopyModelFile(): File {
        val destFile = File(context.filesDir, "hand_landmarker.task")
        if (destFile.exists() && destFile.length() > 1000000) {
            return destFile
        }

        // Try reading from root assets or flutter_assets
        val possibleAssetPaths = listOf(
            "hand_landmarker.task",
            "flutter_assets/assets/hand_landmarker.task",
            "assets/hand_landmarker.task"
        )

        for (assetPath in possibleAssetPaths) {
            try {
                context.assets.open(assetPath).use { input ->
                    FileOutputStream(destFile).use { output ->
                        input.copyTo(output)
                    }
                }
                if (destFile.exists() && destFile.length() > 0) {
                    Log.d("HandScanner", "Copied model from $assetPath to ${destFile.absolutePath}")
                    return destFile
                }
            } catch (_: Exception) {
                // Try next path
            }
        }

        // Return the file path even if copy failed, BaseOptions will attempt direct asset lookup
        return destFile
    }

    private fun processImage(planes: List<ByteArray>, width: Int, height: Int, isFrontCamera: Boolean): List<List<Float>>? {
        val landmarker = handLandmarker ?: return null

        try {
            if (argbArray == null || argbArray!!.size != width * height) {
                argbArray = IntArray(width * height)
            }

            val yBytes = planes[0]
            val uBytes = if (planes.size > 1) planes[1] else yBytes
            val vBytes = if (planes.size > 2) planes[2] else yBytes

            yuvToRgb(yBytes, uBytes, vBytes, width, height, argbArray!!)

            val bitmap = Bitmap.createBitmap(argbArray!!, width, height, Bitmap.Config.ARGB_8888)

            val matrix = Matrix()
            if (isFrontCamera) {
                matrix.postRotate(270f)
                matrix.postScale(-1f, 1f)
            } else {
                matrix.postRotate(90f)
            }

            val rotatedBitmap = Bitmap.createBitmap(bitmap, 0, 0, width, height, matrix, true)
            val mpImage = BitmapImageBuilder(rotatedBitmap).build()

            // Ensure strictly increasing timestamps for RunningMode.VIDEO
            val now = SystemClock.uptimeMillis()
            val timestamp = if (now <= lastTimestampMs) lastTimestampMs + 1 else now
            lastTimestampMs = timestamp

            val result = landmarker.detectForVideo(mpImage, timestamp)

            if (result.landmarks().isNotEmpty()) {
                var leftPoints = emptyList<Float>()
                var rightPoints = emptyList<Float>()
                val handednesses = result.handednesses()

                for (i in result.landmarks().indices) {
                    val hand = result.landmarks()[i]
                    val points = ArrayList<Float>(hand.size * 3)
                    for (lm in hand) {
                        points.add(lm.x())
                        points.add(lm.y())
                        points.add(lm.z())
                    }

                    val label = if (i < handednesses.size && handednesses[i].isNotEmpty()) {
                        handednesses[i][0].categoryName()
                    } else {
                        ""
                    }

                    if (label.equals("Left", ignoreCase = true) && leftPoints.isEmpty()) {
                        leftPoints = points
                    } else if (label.equals("Right", ignoreCase = true) && rightPoints.isEmpty()) {
                        rightPoints = points
                    } else if (leftPoints.isEmpty()) {
                        leftPoints = points
                    } else if (rightPoints.isEmpty()) {
                        rightPoints = points
                    }
                }
                return listOf(leftPoints, rightPoints)
            }
        } catch (e: Exception) {
            Log.e("HandScanner", "Processing Frame Error: ${e.message}")
        }
        return null
    }

    private fun yuvToRgb(yBytes: ByteArray, uBytes: ByteArray, vBytes: ByteArray, width: Int, height: Int, out: IntArray) {
        val yRowStride = yBytes.size / height
        val uvRowStride = if (height > 0) uBytes.size / (height / 2).coerceAtLeast(1) else 1
        val uvPixelStride = if (uBytes.size >= (width / 2) * (height / 2) * 2) 2 else 1

        for (y in 0 until height) {
            for (x in 0 until width) {
                val yIndex = y * yRowStride + x
                val uvIndex = (y / 2) * uvRowStride + (x / 2) * uvPixelStride

                if (yIndex >= yBytes.size || uvIndex >= uBytes.size || uvIndex >= vBytes.size) continue

                val Y = (yBytes[yIndex].toInt() and 0xff)
                val U = (uBytes[uvIndex].toInt() and 0xff) - 128
                val V = (vBytes[uvIndex].toInt() and 0xff) - 128

                val r = (Y + 1.370705 * V).toInt().coerceIn(0, 255)
                val g = (Y - 0.698001 * V - 0.337633 * U).toInt().coerceIn(0, 255)
                val b = (Y + 1.732446 * U).toInt().coerceIn(0, 255)

                out[y * width + x] = (0xFF shl 24) or (r shl 16) or (g shl 8) or b
            }
        }
    }
}
