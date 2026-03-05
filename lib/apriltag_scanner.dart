import 'dart:async';

import 'apriltag_scanner_platform_interface.dart';
import 'models/marker_detection.dart';

export 'models/marker_detection.dart';
export 'scanner_preview.dart';

/// Real-time AprilTag detection for classroom response cards.
///
/// Each card contains an AprilTag marker where:
/// - Marker ID = student ID
/// - Card rotation = selected answer (A/B/C/D)
///
/// Example:
/// ```dart
/// final scanner = ApriltagScanner();
/// await scanner.startScanner();
/// scanner.detections.listen((markers) {
///   for (var m in markers) {
///     print('Student ${m.id} answered ${m.answer}');
///   }
/// });
/// ```
class ApriltagScanner {
  ApriltagScanner() : _platform = ApriltagScannerPlatform.instance;

  final ApriltagScannerPlatform _platform;

  /// Stream of marker detections. Emits continuously while scanning.
  ///
  /// Each event contains a list of [MarkerDetection] for the current frame.
  Stream<List<MarkerDetection>> get detections => _platform.detections;

  /// Starts the camera and AprilTag detection pipeline.
  Future<void> startScanner() => _platform.startScanner();

  /// Stops the camera and detection.
  Future<void> stopScanner() => _platform.stopScanner();
}
