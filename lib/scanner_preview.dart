import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Live camera preview widget for the AprilTag scanner.
///
/// Displays the native CameraX PreviewView via an Android PlatformView.
/// Place this widget in your tree while the scanner is running to see
/// the live camera feed.
///
/// Example:
/// ```dart
/// if (_scanning)
///   Expanded(child: ApriltagScannerPreview()),
/// ```
class ApriltagScannerPreview extends StatelessWidget {
  const ApriltagScannerPreview({super.key});

  static const String _viewType = 'apriltag_scanner/preview';

  @override
  Widget build(BuildContext context) {
    return PlatformViewLink(
      viewType: _viewType,
      surfaceFactory: (context, controller) {
        return AndroidViewSurface(
          controller: controller as AndroidViewController,
          gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        );
      },
      onCreatePlatformView: (params) {
        return PlatformViewsService.initSurfaceAndroidView(
            id: params.id,
            viewType: _viewType,
            layoutDirection: TextDirection.ltr,
          )
          ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
          ..create();
      },
    );
  }
}
