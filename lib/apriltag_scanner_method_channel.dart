import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'apriltag_scanner_platform_interface.dart';
import 'models/marker_detection.dart';

/// Method channel implementation of [ApriltagScannerPlatform].
class MethodChannelApriltagScanner extends ApriltagScannerPlatform {
  @visibleForTesting
  static const MethodChannel _methodChannel =
      MethodChannel('apriltag_scanner');

  @visibleForTesting
  static const EventChannel _eventChannel =
      EventChannel('apriltag_scanner/detections');

  Stream<List<MarkerDetection>>? _detectionsStream;

  @override
  Stream<List<MarkerDetection>> get detections {
    _detectionsStream ??= _eventChannel
        .receiveBroadcastStream()
        .map((dynamic event) {
          if (event == null) return <MarkerDetection>[];
          final map = event as Map<dynamic, dynamic>;
          final markers = map['markers'];
          if (markers == null || markers is! List) return <MarkerDetection>[];
          return (markers as List)
              .map((e) => MarkerDetection.fromJson(Map<dynamic, dynamic>.from(e as Map)))
              .toList();
        });
    return _detectionsStream!;
  }

  @override
  Future<void> startScanner() =>
      _methodChannel.invokeMethod<void>('startScanner');

  @override
  Future<void> stopScanner() =>
      _methodChannel.invokeMethod<void>('stopScanner');
}
