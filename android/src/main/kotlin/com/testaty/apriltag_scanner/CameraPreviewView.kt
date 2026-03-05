package com.testaty.apriltag_scanner

import android.content.Context
import android.view.View
import androidx.camera.view.PreviewView
import io.flutter.plugin.platform.PlatformView

/**
 * PlatformView wrapping a CameraX PreviewView for live camera feed in Flutter.
 */
class CameraPreviewView(context: Context) : PlatformView {

    val previewView: PreviewView = PreviewView(context).apply {
        implementationMode = PreviewView.ImplementationMode.COMPATIBLE
        scaleType = PreviewView.ScaleType.FILL_CENTER
    }

    override fun getView(): View = previewView

    override fun dispose() {
        // PreviewView cleanup handled by CameraController
    }
}
