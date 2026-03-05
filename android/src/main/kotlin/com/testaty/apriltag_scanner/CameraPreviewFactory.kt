package com.testaty.apriltag_scanner

import android.content.Context
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * Factory that creates [CameraPreviewView] instances for Flutter's AndroidView.
 *
 * Notifies a listener when a new preview view is created so the plugin can
 * bind CameraX Preview use case to it.
 */
class CameraPreviewFactory(
    private val onPreviewCreated: (CameraPreviewView) -> Unit
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val view = CameraPreviewView(context)
        onPreviewCreated(view)
        return view
    }
}
