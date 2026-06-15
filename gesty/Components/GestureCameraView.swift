import SwiftUI
import AVFoundation
import Vision
import Combine

struct GestureCameraView: View {
    @Binding var predictedGesture: String
    let holdProgress: Double
    let expectedGesture: String
    let gestureType: GestureType
    let onGestureDetected: (String, GestureType) -> Void

    @StateObject private var cameraManager = GestureCameraManager()
    @AppStorage("debug.handPoseOverlay") private var showHandPoseOverlay: Bool = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Camera preview
                CameraPreview(session: cameraManager.session)
                    .ignoresSafeArea()

                if showHandPoseOverlay {
                    HandPoseOverlay(points: cameraManager.debugPoints, isMirrored: true)
                }

                // Overlay
                VStack {
                    Spacer()

                    if cameraManager.isBufferFilling && gestureType == .dynamic && predictedGesture.isEmpty {
                        Text("Выполняйте жест")
                            .font(GestyTypography.caption)
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.horizontal, GestySpacing.md)
                            .padding(.vertical, GestySpacing.sm)
                            .background(
                                Capsule()
                                    .fill(Color.black.opacity(0.5))
                            )
                            .padding(.bottom, GestySpacing.md)
                    }

                    // Распознанный жест
                    HStack {
                        if !predictedGesture.isEmpty {
                            Text(predictedGesture)
                                .font(GestyTypography.title)
                                .foregroundColor(.white)
                                .padding(.horizontal, GestySpacing.md)
                                .padding(.vertical, GestySpacing.sm)
                                .background(
                                    Capsule()
                                        .fill(
                                            predictedGesture == expectedGesture
                                                ? GestyColors.success.opacity(0.9)
                                                : Color.black.opacity(0.6)
                                        )
                                )
                                .scaleEffect(predictedGesture == expectedGesture ? 1.05 : 1.0)
                                .animation(predictedGesture == expectedGesture ? .easeInOut(duration: 0.5).repeatForever(autoreverses: true) : .default, value: predictedGesture)

                        }
                    }
                    .padding(.bottom, GestySpacing.md)

                    // Progress indicator
                    if holdProgress > 0 {
                        HStack(spacing: GestySpacing.sm) {
                            ProgressView(value: holdProgress)
                                .progressViewStyle(LinearProgressViewStyle(tint: .white))
                                .frame(width: 150)
                                .scaleEffect(y: 1.5)

                            Text("\(Int(holdProgress * 100))%")
                                .font(GestyTypography.caption)
                                .foregroundColor(.white)
                                .monospacedDigit()
                        }
                        .padding(.horizontal, GestySpacing.md)
                        .padding(.vertical, GestySpacing.md)
                        .background(
                            RoundedRectangle(cornerRadius: GestyCornerRadius.medium)
                                .fill(GestyColors.success.opacity(0.8))
                        )
                        .padding(.bottom, GestySpacing.lg)

                    }
                }

                // Corner guides
                CameraGuideOverlay()

                #if DEBUG
                VStack {
                    HStack {
                        Spacer()
                        Button(showHandPoseOverlay ? "Overlay: On" : "Overlay: Off") {
                            showHandPoseOverlay.toggle()
                        }
                        .font(.caption2)
                        .padding(.horizontal, GestySpacing.sm)
                        .padding(.vertical, GestySpacing.xs)
                        .background(
                            Capsule()
                                .fill(Color.black.opacity(0.5))
                        )
                        .foregroundColor(.white)
                    }
                    .padding(.top, GestySpacing.sm)
                    .padding(.horizontal, GestySpacing.sm)

                    Spacer()
                }
                #endif
            }
        }
        .onAppear {
            cameraManager.gestureType = gestureType
            cameraManager.expectedLabel = expectedGesture
            cameraManager.normalizeFn = normalize
            cameraManager.debugOverlayEnabled = showHandPoseOverlay
            cameraManager.onPrediction = { gesture in
                onGestureDetected(gesture, gestureType)
            }
            cameraManager.startSession()
        }
        .onDisappear {
            cameraManager.stopSession()
        }
        .onChange(of: gestureType) { _, newType in
            if newType == .dynamic {
                cameraManager.resetDynamicBuffer()
            }
            cameraManager.gestureType = newType
        }
        .onChange(of: expectedGesture) { _, newLabel in
            cameraManager.expectedLabel = newLabel
            if gestureType == .dynamic {
                cameraManager.resetDynamicBuffer()
            }
        }
        .onChange(of: showHandPoseOverlay) { _, newValue in
            cameraManager.debugOverlayEnabled = newValue
        }
    }
}

// MARK: - Hand Pose Overlay

private struct HandPoseOverlay: View {
    let points: [CGPoint]
    let isMirrored: Bool

    var body: some View {
        GeometryReader { geometry in
            ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                let x = (isMirrored ? (1 - point.x) : point.x) * geometry.size.width
                let y = (1 - point.y) * geometry.size.height
                Circle()
                    .fill(Color.green.opacity(0.8))
                    .frame(width: 6, height: 6)
                    .position(x: x, y: y)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Camera Guide Overlay

struct CameraGuideOverlay: View {
    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height) * 0.7
            let cornerLength: CGFloat = 30
            let lineWidth: CGFloat = 4

            ZStack {
                // Top-left corner
                Path { path in
                    path.move(to: CGPoint(x: 0, y: cornerLength))
                    path.addLine(to: CGPoint(x: 0, y: 0))
                    path.addLine(to: CGPoint(x: cornerLength, y: 0))
                }
                .stroke(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .offset(x: (geometry.size.width - size) / 2, y: (geometry.size.height - size) / 2)

                // Top-right corner
                Path { path in
                    path.move(to: CGPoint(x: size - cornerLength, y: 0))
                    path.addLine(to: CGPoint(x: size, y: 0))
                    path.addLine(to: CGPoint(x: size, y: cornerLength))
                }
                .stroke(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .offset(x: (geometry.size.width - size) / 2, y: (geometry.size.height - size) / 2)

                // Bottom-left corner
                Path { path in
                    path.move(to: CGPoint(x: 0, y: size - cornerLength))
                    path.addLine(to: CGPoint(x: 0, y: size))
                    path.addLine(to: CGPoint(x: cornerLength, y: size))
                }
                .stroke(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .offset(x: (geometry.size.width - size) / 2, y: (geometry.size.height - size) / 2)

                // Bottom-right corner
                Path { path in
                    path.move(to: CGPoint(x: size - cornerLength, y: size))
                    path.addLine(to: CGPoint(x: size, y: size))
                    path.addLine(to: CGPoint(x: size, y: size - cornerLength))
                }
                .stroke(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .offset(x: (geometry.size.width - size) / 2, y: (geometry.size.height - size) / 2)
            }
        }
    }
}

// MARK: - Camera Manager

final class GestureCameraManager: NSObject, ObservableObject {
    @Published var gestureType: GestureType = .static
    @Published var isBufferFilling: Bool = false
    @Published var debugPoints: [CGPoint] = []

    var expectedLabel: String?
    var normalizeFn: ((String, String) -> Bool)?
    var debugOverlayEnabled: Bool = false

    let session = AVCaptureSession()
    private var currentInput: AVCaptureDeviceInput?
    private let classifierService = GestureClassifierService()
    private let handPoseRequest = VNDetectHumanHandPoseRequest()

    var onPrediction: ((String) -> Void)?

    override init() {
        super.init()
        handPoseRequest.maximumHandCount = 1
        setupSession()
    }

    func setupSession() {
        session.beginConfiguration()
        session.sessionPreset = .high

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                   for: .video,
                                                   position: .front) else {
            session.commitConfiguration()
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(input) {
                session.addInput(input)
                currentInput = input
            }
        } catch {
            print("Camera input error: \(error)")
        }

        let output = AVCaptureVideoDataOutput()
        output.setSampleBufferDelegate(self, queue: DispatchQueue(label: "gesture.camera.queue"))

        if session.canAddOutput(output) {
            session.addOutput(output)

            if let connection = output.connection(with: .video) {
                connection.videoRotationAngle = 90
                connection.isVideoMirrored = true
            }
        }

        session.commitConfiguration()
    }

    func startSession() {
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            guard granted else { return }
            DispatchQueue.global(qos: .userInitiated).async {
                self?.session.startRunning()
            }
        }
    }

    func stopSession() {
        classifierService.reset(gestureType: gestureType)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            self?.session.stopRunning()
        }
    }

    func resetDynamicBuffer() {
        classifierService.reset(gestureType: .dynamic)
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

extension GestureCameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let handler = VNImageRequestHandler(
            cvPixelBuffer: pixelBuffer,
            orientation: .up,
            options: [:]
        )

        do {
            try handler.perform([handPoseRequest])

            guard let observation = handPoseRequest.results?.first else { return }

            if debugOverlayEnabled {
                let points = (try? observation.recognizedPoints(.all)) ?? [:]
                let normalizedPoints = points.values
                    .filter { $0.confidence > 0.3 }
                    .map { CGPoint(x: CGFloat($0.x), y: CGFloat($0.y)) }
                DispatchQueue.main.async { [weak self] in
                    self?.debugPoints = normalizedPoints
                }
            }

            if gestureType == .dynamic {
                let filling = !classifierService.isDynamicBufferFull(gestureType: gestureType)
                DispatchQueue.main.async { [weak self] in
                    self?.isBufferFilling = filling
                }
            }

            let gesture = classifierService.classify(
                observation,
                gestureType: gestureType,
                expectedLabel: expectedLabel,
                normalize: normalizeFn ?? { _, _ in false }
            )
            DispatchQueue.main.async { [weak self] in
                if let gesture = gesture {
                    self?.onPrediction?(gesture)
                }
            }
        } catch let error as NSError {
            print("Vision error: \(error.localizedDescription)")
        }
    }
}

#Preview {
    GestureCameraView(
        predictedGesture: .constant("А"),
        holdProgress: 0.5,
        expectedGesture: "А",
        gestureType: .static,
        onGestureDetected: { _, _ in }
    )
    .frame(height: 300)
}

private func normalize(_ s1: String, _ s2: String) -> Bool {
    let mapping: [Character: Character] = [
        "a": "а", "b": "б", "v": "в", "g": "г", "d": "д", "e": "е",
        "k": "к", "l": "л", "m": "м", "n": "н", "o": "о", "p": "п",
        "r": "р", "s": "с", "t": "т", "u": "у", "x": "х", "y": "у"
    ]
    let norm1 = s1.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().map { mapping[$0] ?? $0 }
    let norm2 = s2.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().map { mapping[$0] ?? $0 }
    return String(norm1) == String(norm2)
}
