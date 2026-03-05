// Integration test for apriltag_scanner plugin.
//
// Run on a device with camera: flutter test integration_test/

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:apriltag_scanner/apriltag_scanner.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('startScanner and stopScanner', (WidgetTester tester) async {
    final scanner = ApriltagScanner();
    await scanner.startScanner();
    await scanner.stopScanner();
  });
}
