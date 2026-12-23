package com.m3ak.m3ak

import android.graphics.Bitmap
import android.graphics.Matrix
import android.os.SystemClock
import android.util.Log
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.framework.image.MPImage
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.core.Delegate
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker.HandLandmarkerOptions
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker.PoseLandmarkerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val CHANNEL = "mediapipe_hand"
    private var handLandmarker: HandLandmarker? = null
    private var poseLandmarker: PoseLandmarker? = null
    private val backgroundExecutor = Executors.newSingleThreadExecutor()
    private var argbArray: IntArray? = null
    private var lastHandTimestampMs = 0L
    private var lastPoseTimestampMs = 0L
    private var lastHandInitAttemptMs = 0L
    private var lastPoseInitAttemptMs = 0L
    private var initError: String? = null
    private var poseInitError: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        setupMediaPipe()
        setupPoseLandmarker()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkStatus" -> {
                    if (handLandmarker != null) {
                        result.success("READY")
                    } else {
                        result.success(initError ?: "NOT_INITIALIZED")
                    }
                }
                "checkPoseStatus" -> {
                    if (poseLandmarker != null) {
                        result.success("READY")
                    } else {
                        result.success(poseInitError ?: "NOT_INITIALIZED")
                    }
                }
                "detectHand" -> {
                    if (handLandmarker == null) {
                        val now = SystemClock.uptimeMillis()
                        if (now - lastHandInitAttemptMs > 5000L) {
                            setupMediaPipe()
                        }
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
                "detectPoseAndHands" -> {
                    val now = SystemClock.uptimeMillis()
                    if (handLandmarker == null && now - lastHandInitAttemptMs > 5000L) {
                        setupMediaPipe()
                    }
                    if (poseLandmarker == null && now - lastPoseInitAttemptMs > 5000L) {
                        setupPoseLandmarker()
                    }
                    if (handLandmarker == null && poseLandmarker == null) {
                        result.error(
                            "NOT_INITIALIZED",
                            initError ?: poseInitError ?: "MediaPipe landmarkers failed to initialize",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    val planes = call.argument<List<ByteArray>>("planes")
                    val width = call.argument<Int>("width") ?: 0
                    val height = call.argument<Int>("height") ?: 0
                    val isFrontCamera = call.argument<Boolean>("isFrontCamera") ?: true

                    if (planes != null && planes.isNotEmpty() && width > 0 && height > 0) {
                        backgroundExecutor.execute {
                            try {
                                val payload = processPoseAndHands(planes, width, height, isFrontCamera)
                                runOnUiThread { result.success(payload) }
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
        lastHandInitAttemptMs = SystemClock.uptimeMillis()
        try {
            val baseOptions = resolveBaseOptions("hand_landmarker.task")

            val options = HandLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setMinHandDetectionConfidence(0.15f)
                .setMinTrackingConfidence(0.15f)
                .setNumHands(2)
                .setRunningMode(RunningMode.VIDEO)
                .build()

            handLandmarker = HandLandmarker.createFromOptions(context, options)
            initError = null
            Log.d("HandScanner", "✅ MediaPipe HandLandmarker Initialized Successfully")
        } catch (e: Exception) {
            initError = "خطأ تهيئة تتبع اليد: ${e.message}"
            Log.e("HandScanner", "❌ Hand Setup Error: ${e.message}", e)
        }
    }

    private fun setupPoseLandmarker() {
        lastPoseInitAttemptMs = SystemClock.uptimeMillis()
        try {
            val baseOptions = resolveBaseOptions("pose_landmarker_lite.task")

            val options = PoseLandmarkerOptions.builder()
                .setBaseOptions(baseOptions)
                .setMinPoseDetectionConfidence(0.5f)
                .setMinPosePresenceConfidence(0.5f)
                .setMinTrackingConfidence(0.5f)
                .setNumPoses(1)
                .setRunningMode(RunningMode.VIDEO)
                .build()

            poseLandmarker = PoseLandmarker.createFromOptions(context, options)
            poseInitError = null
            Log.d("PoseScanner", "✅ MediaPipe PoseLandmarker Initialized Successfully")
        } catch (e: Exception) {
            poseInitError = "خطأ تهيئة تتبع الجسم: ${e.message}"
            Log.e("PoseScanner", "❌ Pose Setup Error: ${e.message}", e)
        }
    }

    // Loads MediaPipe task model via relative asset path first, falling back to direct ByteBuffer.
    private fun resolveBaseOptions(fileName: String): BaseOptions {
        val possibleAssetPaths = listOf(
            fileName,
            "flutter_assets/assets/$fileName",
            "assets/$fileName"
        )

        for (assetPath in possibleAssetPaths) {
            val exists = try {
                context.assets.open(assetPath).use { true }
            } catch (_: Exception) {
                false
            }
            if (exists) {
                Log.d("MediaPipeModel", "Resolved asset path: $assetPath")
                return BaseOptions.builder()
                    .setModelAssetPath(assetPath)
                    .setDelegate(Delegate.CPU)
                    .build()
            }
        }

        // Fallback: load from disk or asset into a direct ByteBuffer
        val modelFile = getOrCopyModelFile(fileName)
        if (modelFile.exists() && modelFile.length() > 0) {
            val bytes = modelFile.readBytes()
            val buffer = ByteBuffer.allocateDirect(bytes.size)
            buffer.put(bytes)
            buffer.rewind()
            Log.d("MediaPipeModel", "Loaded $fileName via direct ByteBuffer (${bytes.size} bytes)")
            return BaseOptions.builder()
                .setModelAssetBuffer(buffer)
                .setDelegate(Delegate.CPU)
                .build()
        }

        throw IllegalStateException("Model file not found: $fileName")
    }

    // Ensures the task model file is available as a real file on disk
    private fun getOrCopyModelFile(fileName: String): File {
        val destFile = File(context.filesDir, fileName)
        if (destFile.exists() && destFile.length() > 100000) {
            return destFile
        }

        val possibleAssetPaths = listOf(
            fileName,
            "flutter_assets/assets/$fileName",
            "assets/$fileName"
        )

        for (assetPath in possibleAssetPaths) {
            try {
                context.assets.open(assetPath).use { input ->
                    FileOutputStream(destFile).use { output ->
                        input.copyTo(output)
                    }
                }
                if (destFile.exists() && destFile.length() > 0) {
                    Log.d("MediaPipeModel", "Copied $fileName from $assetPath to ${destFile.absolutePath}")
                    return destFile
                }
            } catch (_: Exception) {
                // Try next path
            }
        }

        return destFile
    }

    private fun decodeToMpImage(
        planes: List<ByteArray>,
        width: Int,
        height: Int,
        isFrontCamera: Boolean
    ): MPImage {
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
        return BitmapImageBuilder(rotatedBitmap).build()
    }

    private fun nextHandTimestampMs(): Long {
        val now = SystemClock.uptimeMillis()
        val timestamp = if (now <= lastHandTimestampMs) lastHandTimestampMs + 1 else now
        lastHandTimestampMs = timestamp
        return timestamp
    }

    private fun nextPoseTimestampMs(): Long {
        val now = SystemClock.uptimeMillis()
        val timestamp = if (now <= lastPoseTimestampMs) lastPoseTimestampMs + 1 else now
        lastPoseTimestampMs = timestamp
        return timestamp
    }

    private fun detectHandsFromMpImage(mpImage: MPImage): Pair<List<Float>, List<Float>> {
        val landmarker = handLandmarker ?: return Pair(emptyList(), emptyList())
        val result = landmarker.detectForVideo(mpImage, nextHandTimestampMs())

        var leftPoints = emptyList<Float>()
        var rightPoints = emptyList<Float>()

        if (result.landmarks().isNotEmpty()) {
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
        }
        return Pair(leftPoints, rightPoints)
    }

    private fun detectPoseFromMpImage(mpImage: MPImage): List<Float> {
        val landmarker = poseLandmarker ?: return emptyList()
        val result = landmarker.detectForVideo(mpImage, nextPoseTimestampMs())
        val poses = result.landmarks()
        if (poses.isEmpty()) {
            return emptyList()
        }
        val pose = poses[0]
        val points = ArrayList<Float>(pose.size * 3)
        for (lm in pose) {
            points.add(lm.x())
            points.add(lm.y())
            points.add(lm.z())
        }
        return points
    }

    private fun processImage(
        planes: List<ByteArray>,
        width: Int,
        height: Int,
        isFrontCamera: Boolean
    ): List<List<Float>>? {
        if (handLandmarker == null) return null

        try {
            val mpImage = decodeToMpImage(planes, width, height, isFrontCamera)
            val (leftPoints, rightPoints) = detectHandsFromMpImage(mpImage)
            if (leftPoints.isNotEmpty() || rightPoints.isNotEmpty()) {
                return listOf(leftPoints, rightPoints)
            }
        } catch (e: Exception) {
            Log.e("HandScanner", "Processing Frame Error: ${e.message}")
        }
        return null
    }

    private fun processPoseAndHands(
        planes: List<ByteArray>,
        width: Int,
        height: Int,
        isFrontCamera: Boolean
    ): Map<String, List<Float>> {
        val mpImage = decodeToMpImage(planes, width, height, isFrontCamera)

        val (leftPoints, rightPoints) = try {
            detectHandsFromMpImage(mpImage)
        } catch (e: Exception) {
            Log.e("HandScanner", "Processing Hands Error: ${e.message}")
            Pair(emptyList(), emptyList())
        }

        val posePoints = try {
            detectPoseFromMpImage(mpImage)
        } catch (e: Exception) {
            Log.e("PoseScanner", "Processing Pose Error: ${e.message}")
            emptyList()
        }

        return mapOf(
            "pose" to posePoints,
            "leftHand" to leftPoints,
            "rightHand" to rightPoints
        )
    }

    private fun yuvToRgb(
        yBytes: ByteArray,
        uBytes: ByteArray,
        vBytes: ByteArray,
        width: Int,
        height: Int,
        out: IntArray
    ) {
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

    override fun onDestroy() {
        backgroundExecutor.shutdown()
        handLandmarker?.close()
        handLandmarker = null
        poseLandmarker?.close()
        poseLandmarker = null
        super.onDestroy()
    }
}
