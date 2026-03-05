import 'package:flutter_test/flutter_test.dart';
import 'package:apriltag_scanner/apriltag_scanner.dart';
import 'package:apriltag_scanner/apriltag_scanner_platform_interface.dart';
import 'package:apriltag_scanner/apriltag_scanner_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockApriltagScannerPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements ApriltagScannerPlatform {
  @override
  Stream<List<MarkerDetection>> get detections => Stream.value([]);

  @override
  Future<void> startScanner() => Future.value();

  @override
  Future<void> stopScanner() => Future.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('$MethodChannelApriltagScanner is the default instance', () {
    expect(ApriltagScannerPlatform.instance, isInstanceOf<MethodChannelApriltagScanner>());
  });

  test('startScanner and stopScanner', () async {
    final fakePlatform = MockApriltagScannerPlatform();
    ApriltagScannerPlatform.instance = fakePlatform;
    final scanner = ApriltagScanner();

    await scanner.startScanner();
    await scanner.stopScanner();
  });
}
