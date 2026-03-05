import AVFoundation
import Foundation

class CameraController: NSObject {
    private let targetWidth = 640
    private let targetHeight = 480
    private let targetFPS = 30
    private let minFrameInterval: TimeInterval = 1.0 / 30.0

    private var captureSession: AVCaptureSession?
    private var videoOutput: AVCaptureVideoDataOutput?
    private let processingQueue = DispatchQueue(label: "apriltag.processing")
    private let detector = ApriltagDetectorBridge()
    private var lastFrameTime: CFTimeInterval = 0
    private var onDetections: (([[String: Any]]) -> Void)?

    func start(onDetections: @escaping ([[String: Any]]) -> Void) -> Bool {
        self.onDetections = onDetections
        guard detector.initialize() else { return false }

        let session = AVCaptureSession()
        session.sessionPreset = .hd1920x1080

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            return false
        }
        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        ]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: processingQueue)
        if session.canAddOutput(output) {
            session.addOutput(output)
        }

        session.startRunning()
        captureSession = session
        videoOutput = output
        return true
    }

    func stop() {
        captureSession?.stopRunning()
        captureSession = nil
        videoOutput = nil
        onDetections = nil
    }
}

extension CameraController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = CACurrentMediaTime()
        if now - lastFrameTime < minFrameInterval { return }
        lastFrameTime = now

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        let format = CVPixelBufferGetPixelFormatType(pixelBuffer)
        guard format == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange || format == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange else { return }

        let srcWidth = CVPixelBufferGetWidthOfPlane(pixelBuffer, 0)
        let srcHeight = CVPixelBufferGetHeightOfPlane(pixelBuffer, 0)
        let srcBytesPerRow = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)
        guard let srcBase = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0) else { return }

        let processWidth = targetWidth
        let processHeight = targetHeight
        let scaleX = Double(srcWidth) / Double(processWidth)
        let scaleY = Double(srcHeight) / Double(processHeight)

        var grayBuffer = [UInt8](repeating: 0, count: processWidth * processHeight)
        let srcPtr = srcBase.assumingMemoryBound(to: UInt8.self)
        for y in 0..<processHeight {
            let srcY = Int(Double(y) * scaleY)
            for x in 0..<processWidth {
                let srcX = Int(Double(x) * scaleX)
                grayBuffer[y * processWidth + x] = srcPtr[srcY * srcBytesPerRow + srcX]
            }
        }

        grayBuffer.withUnsafeMutableBufferPointer { buf in
            guard let base = buf.baseAddress else { return }
            let results = detector.detectInGrayImage(base, width: processWidth, height: processHeight)
            let markers = results.map { r in
                [
                    "id": r.id,
                    "answer": r.answer,
                    "rotation": r.rotation,
                    "confidence": r.confidence,
                    "x": r.x,
                    "y": r.y
                ] as [String: Any]
            }
            if !markers.isEmpty {
                DispatchQueue.main.async { [weak self] in
                    self?.onDetections?(markers)
                }
            }
        }
    }
}
