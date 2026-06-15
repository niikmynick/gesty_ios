import SwiftUI
import AVFoundation
import Vision

struct CameraView: View {
    @Binding var isPresented: Bool

    @State private var session = AVCaptureSession()
    @State private var currentInput: AVCaptureDeviceInput?
    @State private var isFrontCamera = false

    @State private var predictedLetter: String = ""
    private let gestureService = GestureInferenceService()
    
    @State private var coordinator: CameraCoordinator?

    var body: some View {
        ZStack {
            CameraPreview(session: session)
                .edgesIgnoringSafeArea(.all)

            VStack {
                HStack {
                    Spacer()
                    Button(action: switchCamera) {
                        Image(systemName: "camera.rotate")
                            .padding()
                            .background(Color.white.opacity(0.7))
                            .clipShape(Circle())
                    }
                }
                .padding()

                VStack {
                    Text(predictedLetter)
                        .font(.system(size: 60, weight: .bold))
                        .foregroundColor(.green)
                        .padding()
                        .background(Color.black.opacity(0.5))
                        .cornerRadius(10)

                    Spacer()

                    Button(action: {
                        stopCamera()
                        isPresented = false
                    }) {
                        Text("Закрыть камеру")
                            .padding()
                            .background(Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .padding(.bottom, 30)
                }
            }
        }
        .onAppear {
            AVCaptureDevice.requestAccess(for: .video) { granted in
                guard granted else {
                    print("Доступ к камере запрещён")
                    return
                }
                DispatchQueue.main.async {
                    setupCamera()
                }
            }
        }
    }

    // MARK: - Camera setup

    func setupCamera() {
        session.beginConfiguration()
        session.sessionPreset = .high

        let position: AVCaptureDevice.Position = .back
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                   for: .video,
                                                   position: position) else {
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(input) {
                session.addInput(input)
                currentInput = input
            }
        } catch {
            print("Ошибка камеры: \(error)")
        }
        
        let output = AVCaptureVideoDataOutput()

        let coordinator = CameraCoordinator(
            gestureService: gestureService,
            onPrediction: { letter in
                self.predictedLetter = letter
            }
        )

        self.coordinator = coordinator

        output.setSampleBufferDelegate(
            coordinator,
            queue: DispatchQueue(label: "camera.frame.queue")
        )

        if session.canAddOutput(output) {
            session.addOutput(output)
        }

        session.commitConfiguration()
        session.startRunning()
    }

    func stopCamera() {
        session.stopRunning()
        if let input = currentInput {
            session.removeInput(input)
        }
    }

    func switchCamera() {
        guard let currentInput else { return }

        session.beginConfiguration()
        session.removeInput(currentInput)

        let newPosition: AVCaptureDevice.Position = isFrontCamera ? .back : .front

        guard let newDevice = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                      for: .video,
                                                      position: newPosition) else {
            session.commitConfiguration()
            return
        }

        do {
            let newInput = try AVCaptureDeviceInput(device: newDevice)
            if session.canAddInput(newInput) {
                session.addInput(newInput)
                self.currentInput = newInput
                isFrontCamera.toggle()
            }
        } catch {
            print("Ошибка переключения камеры: \(error)")
        }

        session.commitConfiguration()
    }
}


final class CameraCoordinator: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {

    private let gestureService: GestureInferenceService
    private let onPrediction: (String) -> Void

    private let request = VNDetectHumanHandPoseRequest()

    init(
        gestureService: GestureInferenceService,
        onPrediction: @escaping (String) -> Void
    ) {
        self.gestureService = gestureService
        self.onPrediction = onPrediction
        super.init()
    }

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
            try handler.perform([request])

            guard let observation = request.results?.first else { return }

            if let letter = gestureService.predict(from: observation) {
                DispatchQueue.main.async {
                    self.onPrediction(letter)
                }
            }
        } catch {
            print("Vision error: \(error)")
        }
    }
}
