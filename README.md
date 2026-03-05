# apriltag_scanner

Real-time AprilTag detection for classroom response cards. Native camera capture and detection on **Android** and **iOS**.

## Features

- **Native performance**: Camera and detection run entirely on the device—no image frames sent over method channels
- **EventChannel streaming**: Continuous detection results streamed to Flutter
- **tag36h11**: Uses the standard AprilTag 36h11 dictionary
- **Multi-marker**: Detects 50+ markers per frame
- **Answer mapping**: Card rotation maps to A/B/C/D (315°–45° → A, 45°–135° → B, etc.)

## Supported Platforms

| Platform | Status |
|----------|--------|
| Android  | ✅ Supported |
| iOS      | ✅ Supported |
| Web      | ❌ Use OpenCV.js separately |
| macOS    | ❌ Not implemented |

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  apriltag_scanner:
    path: ../apriltag_scanner  # or pub.dev when published
```

## Usage

```dart
import 'package:apriltag_scanner/apriltag_scanner.dart';

final scanner = ApriltagScanner();

// Start scanning
await scanner.startScanner();

// Listen to detections
scanner.detections.listen((markers) {
  for (var m in markers) {
    print('Student ${m.id} answered ${m.answer}');
  }
});

// Stop when done
await scanner.stopScanner();
```

## API

### `startScanner()`
Starts the camera and AprilTag detection pipeline.

### `stopScanner()`
Stops the camera and detection.

### `detections` (Stream<List<MarkerDetection>>)
Continuous stream of marker detections. Each event contains a list for the current frame.

### MarkerDetection

| Field       | Type   | Description                          |
|-------------|--------|--------------------------------------|
| `id`        | int    | AprilTag marker ID (e.g., student ID)|
| `answer`    | String | A, B, C, or D                        |
| `rotation`  | double | Degrees 0–360                        |
| `confidence`| double | 0.0–1.0                              |
| `x`, `y`    | double | Normalized center (0.0–1.0)          |

## Permissions

### Android
Add to `AndroidManifest.xml` (or use the plugin's merged manifest):
```xml
<uses-permission android:name="android.permission.CAMERA" />
```

### iOS
Add to `Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>This app uses the camera to scan AprilTag response cards.</string>
```

## Dependencies

- **Android**: OpenCV 4.5.3, CameraX, Kotlin coroutines
- **iOS**: OpenCV 4.3, AVFoundation

## Example

See the `example/` directory for a full Flutter app that demonstrates the scanner.
