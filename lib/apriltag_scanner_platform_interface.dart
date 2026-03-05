import 'dart:async';

import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'apriltag_scanner_method_channel.dart';
import 'models/marker_detection.dart';

abstract class ApriltagScannerPlatform extends PlatformInterface {
  ApriltagScannerPlatform() : super(token: _token);

  static final Object _token = Object();

  static ApriltagScannerPlatform _instance = MethodChannelApriltagScanner();

  static ApriltagScannerPlatform get instance => _instance;

  static set instance(ApriltagScannerPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Stream of marker detections from the native scanner.
  Stream<List<MarkerDetection>> get detections;

  /// Starts the camera and AprilTag detection.
  Future<void> startScanner();

  /// Stops the camera and detection.
  Future<void> stopScanner();
}
