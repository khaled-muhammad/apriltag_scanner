package com.testaty.apriltag_scanner

import android.util.Log
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import org.opencv.android.OpenCVLoader
import org.opencv.core.CvType
import org.opencv.core.Mat
import org.opencv.imgproc.Imgproc
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

/**
 * Camera controller using CameraX ImageAnalysis + Preview.
 * Captures frames, converts to grayscale, runs AprilTag detection, emits results.
 * Optionally binds a PreviewView for live camera feed display.
 */
class CameraController(
    private val context: android.content.Context,
    private val lifecycleOwner: LifecycleOwner,
    private val onDetections: (List<ApriltagDetector.MarkerResult>) -> Unit
) {
    companion object {
        private const val TAG = "ApriltagCamera"
        private const val TARGET_WIDTH = 640
        private const val TARGET_HEIGHT = 480
        private const val TARGET_FPS = 30
    }

    private var cameraProvider: ProcessCameraProvider? = null
    private var analysisUseCase: ImageAnalysis? = null
    private var previewUseCase: Preview? = null
    private val executor: ExecutorService = Executors.newSingleThreadExecutor()
    private val detector = ApriltagDetector()
    private var lastFrameTime = 0L
    private val minFrameInterval = 1000L / TARGET_FPS
    private var frameCount = 0L

    private lateinit var grayMat: Mat
    private lateinit var rgbMat: Mat

    /** Optional PreviewView to render the live camera feed. */
    var previewView: PreviewView? = null

    suspend fun start(): Boolean = suspendCoroutine { cont ->
        if (OpenCVLoader.initDebug()) {
            Log.d(TAG, "OpenCV initialized successfully")
            grayMat = Mat()
            rgbMat = Mat()
            startCamera(cont)
        } else {
            Log.e(TAG, "OpenCV init failed")
            cont.resume(false)
        }
    }

    private fun startCamera(cont: kotlin.coroutines.Continuation<Boolean>) {
        ProcessCameraProvider.getInstance(context).addListener({
            try {
                cameraProvider = ProcessCameraProvider.getInstance(context).get()
                if (!detector.initialize()) {
                    Log.e(TAG, "AprilTag detector init failed")
                    cont.resume(false)
                    return@addListener
                }
                Log.d(TAG, "AprilTag detector initialized, binding use cases")
                bindUseCases()
                cont.resume(true)
            } catch (e: Exception) {
                Log.e(TAG, "Camera start failed", e)
                cont.resume(false)
            }
        }, ContextCompat.getMainExecutor(context))
    }

    private fun bindUseCases() {
        val provider = cameraProvider ?: return

        // ImageAnalysis for AprilTag detection
        val imageAnalysis = ImageAnalysis.Builder()
            .setTargetResolution(android.util.Size(TARGET_WIDTH, TARGET_HEIGHT))
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_RGBA_8888)
            .build()
            .also {
                it.setAnalyzer(executor) { imageProxy ->
                    processFrame(imageProxy)
                }
            }
        analysisUseCase = imageAnalysis

        // Preview for live camera feed (if a PreviewView was provided)
        val preview = Preview.Builder()
            .build()
        previewView?.let { pv ->
            preview.setSurfaceProvider(pv.surfaceProvider)
        }
        previewUseCase = preview

        try {
            provider.unbindAll()
            provider.bindToLifecycle(
                lifecycleOwner,
                CameraSelector.DEFAULT_BACK_CAMERA,
                preview,
                imageAnalysis
            )
        } catch (e: Exception) {
            Log.e(TAG, "Bind failed", e)
        }
    }

    private fun processFrame(imageProxy: ImageProxy) {
        val now = System.currentTimeMillis()
        if (now - lastFrameTime < minFrameInterval) {
            imageProxy.close()
            return
        }
        lastFrameTime = now

        try {
            val width = imageProxy.width
            val height = imageProxy.height
            val plane = imageProxy.planes[0]
            val buffer = plane.buffer
            val rowStride = plane.rowStride
            val pixelStride = plane.pixelStride

            val bytes = ByteArray(buffer.remaining())
            buffer.rewind()
            buffer.get(bytes)

            rgbMat.create(height, width, CvType.CV_8UC4)
            if (rowStride == width * pixelStride) {
                rgbMat.put(0, 0, bytes)
            } else {
                for (row in 0 until height) {
                    rgbMat.put(row, 0, bytes.copyOfRange(row * rowStride, row * rowStride + width * pixelStride))
                }
            }
            Imgproc.cvtColor(rgbMat, grayMat, Imgproc.COLOR_RGBA2GRAY)

            val results = detector.detect(grayMat, width, height)
            frameCount++
            if (frameCount % 60 == 0L) {
                Log.d(TAG, "Processed $frameCount frames, last frame: ${width}x${height}, detections: ${results.size}")
            }
            if (results.isNotEmpty()) {
                Log.d(TAG, "Found ${results.size} markers in frame")
                onDetections(results)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Frame processing error", e)
        } finally {
            imageProxy.close()
        }
    }

    fun stop() {
        analysisUseCase?.clearAnalyzer()
        cameraProvider?.unbindAll()
        analysisUseCase = null
        previewUseCase = null
        cameraProvider = null
        executor.shutdown()
        if (::grayMat.isInitialized) grayMat.release()
        if (::rgbMat.isInitialized) rgbMat.release()
    }
}
