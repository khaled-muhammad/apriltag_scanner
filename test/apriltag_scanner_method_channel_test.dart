import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:apriltag_scanner/apriltag_scanner_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MethodChannelApriltagScanner platform;
  const MethodChannel methodChannel = MethodChannel('apriltag_scanner');

  setUp(() {
    platform = MethodChannelApriltagScanner();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'startScanner' || methodCall.method == 'stopScanner') {
        return null;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
  });

  test('startScanner', () async {
    await platform.startScanner();
  });

  test('stopScanner', () async {
    await platform.stopScanner();
  });
}
