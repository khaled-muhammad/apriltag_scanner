import Flutter
import UIKit

public class ApriltagScannerPlugin: NSObject, FlutterPlugin {
    private var eventSink: FlutterEventSink?
    private var cameraController: CameraController?
    private let eventChannelName = "apriltag_scanner/detections"

    public static func register(with registrar: FlutterPluginRegistrar) {
        let methodChannel = FlutterMethodChannel(name: "apriltag_scanner", binaryMessenger: registrar.messenger())
        let instance = ApriltagScannerPlugin()
        registrar.addMethodCallDelegate(instance, channel: methodChannel)

        let eventChannel = FlutterEventChannel(name: instance.eventChannelName, binaryMessenger: registrar.messenger())
        eventChannel.setStreamHandler(instance)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "startScanner":
            if startScanner() {
                result(nil)
            } else {
                result(FlutterError(code: "START_FAILED", message: "Failed to start camera", details: nil))
            }
        case "stopScanner":
            stopScanner()
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func startScanner() -> Bool {
        stopScanner()
        let controller = CameraController()
        let success = controller.start { [weak self] markers in
            self?.eventSink?(["markers": markers])
        }
        if success {
            cameraController = controller
        }
        return success
    }

    private func stopScanner() {
        cameraController?.stop()
        cameraController = nil
    }
}

extension ApriltagScannerPlugin: FlutterStreamHandler {
    public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        eventSink = events
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }
}
