package com.testaty.apriltag_scanner

import android.Manifest
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlin.coroutines.resume
import kotlin.coroutines.suspendCoroutine

/** ApriltagScannerPlugin - streams AprilTag detections via EventChannel */
class ApriltagScannerPlugin : FlutterPlugin, MethodCallHandler, ActivityAware,
    PluginRegistry.RequestPermissionsResultListener {

    companion object {
        private const val TAG = "ApriltagPlugin"
        private const val CAMERA_PERMISSION_REQUEST_CODE = 9796
    }

    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private var eventSink: EventChannel.EventSink? = null
    private var cameraController: CameraController? = null
    private var activity: android.app.Activity? = null
    private var applicationContext: android.content.Context? = null
    private var activityBinding: ActivityPluginBinding? = null
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    private val mainHandler = Handler(Looper.getMainLooper())
    private var permissionContinuation: kotlin.coroutines.Continuation<Boolean>? = null
    private var currentPreviewView: CameraPreviewView? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = binding.applicationContext
        methodChannel = MethodChannel(binding.binaryMessenger, "apriltag_scanner")
        methodChannel.setMethodCallHandler(this)
        eventChannel = EventChannel(binding.binaryMessenger, "apriltag_scanner/detections")
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })

        // Register the camera preview PlatformView
        binding.platformViewRegistry.registerViewFactory(
            "apriltag_scanner/preview",
            CameraPreviewFactory { previewView ->
                currentPreviewView = previewView
                // If the scanner is already running, attach the preview
                cameraController?.previewView = previewView.previewView
            }
        )
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
        applicationContext = null
        scope.cancel()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivity() {
        stopScanner()
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        activity = null
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): Boolean {
        if (requestCode == CAMERA_PERMISSION_REQUEST_CODE) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            permissionContinuation?.resume(granted)
            permissionContinuation = null
            return true
        }
        return false
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "startScanner" -> {
                scope.launch {
                    try {
                        startScanner()
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("START_FAILED", e.message, null)
                    }
                }
            }
            "stopScanner" -> {
                stopScanner()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private suspend fun ensureCameraPermission(): Boolean {
        val act = activity ?: return false
        if (ContextCompat.checkSelfPermission(act, Manifest.permission.CAMERA)
            == PackageManager.PERMISSION_GRANTED
        ) {
            return true
        }
        return suspendCoroutine { cont ->
            permissionContinuation = cont
            ActivityCompat.requestPermissions(
                act,
                arrayOf(Manifest.permission.CAMERA),
                CAMERA_PERMISSION_REQUEST_CODE
            )
        }
    }

    private suspend fun startScanner() {
        val act = activity
        val ctx = applicationContext
        if (act == null || ctx == null) {
            throw IllegalStateException("Activity not available. Ensure plugin is used from an Activity context.")
        }

        if (!ensureCameraPermission()) {
            throw SecurityException("Camera permission denied. Please grant camera access to use the scanner.")
        }

        cameraController?.stop()
        val lifecycleOwner = act as LifecycleOwner
        val controller = CameraController(ctx, lifecycleOwner) { markers ->
            emitDetections(markers)
        }

        // Attach the PreviewView if one has been created by Flutter
        currentPreviewView?.let { pv ->
            controller.previewView = pv.previewView
        }

        cameraController = controller
        withContext(Dispatchers.IO) {
            controller.start()
        }
    }

    private fun stopScanner() {
        cameraController?.stop()
        cameraController = null
    }

    private fun emitDetections(markers: List<ApriltagDetector.MarkerResult>) {
        Log.d(TAG, "Detected ${markers.size} markers")
        val sink = eventSink ?: run {
            Log.w(TAG, "No event sink registered, dropping detections")
            return
        }
        val list = markers.map { m ->
            mapOf(
                "id" to m.id,
                "answer" to m.answer,
                "rotation" to m.rotation,
                "confidence" to m.confidence,
                "x" to m.x,
                "y" to m.y
            )
        }
        val payload = mapOf("markers" to list)
        // EventSink.success() must be called on the main thread
        mainHandler.post {
            try {
                sink.success(payload)
            } catch (e: Exception) {
                Log.e(TAG, "Failed to emit detections", e)
            }
        }
    }
}
