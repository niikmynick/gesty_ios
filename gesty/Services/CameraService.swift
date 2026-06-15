import AVFoundation
import Vision
import UIKit
import Combine

final class CameraService: NSObject, ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var isSessionRunning = false
    @Published var cameraPosition: AVCaptureDevice.Position = .front
    @Published var permissionGranted = false
    
    // MARK: - Public Properties
    
    let session = AVCaptureSession()
    var onFrameProcessed: ((CVPixelBuffer) -> Void)?
    
    // MARK: - Private Properties
    
    private var currentInput: AVCaptureDeviceInput?
    private let sessionQueue = DispatchQueue(label: "com.gesty.camera.session")
    private let outputQueue = DispatchQueue(label: "com.gesty.camera.output")
    
    // MARK: - Initialization
    
    override init() {
        super.init()
        checkPermissions()
    }
    
    // MARK: - Permissions
    
    func checkPermissions() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            permissionGranted = true
        case .notDetermined:
            requestPermission()
        default:
            permissionGranted = false
        }
    }
    
    private func requestPermission() {
        AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
            DispatchQueue.main.async {
                self?.permissionGranted = granted
            }
        }
    }
    
    // MARK: - Session Control
    
    func configureSession() {
        guard permissionGranted else { return }
        
        sessionQueue.async { [weak self] in
            self?.setupSession()
        }
    }
    
    private func setupSession() {
        session.beginConfiguration()
        session.sessionPreset = .high
        
        guard let device = AVCaptureDevice.default(
            .builtInWideAngleCamera,
            for: .video,
            position: cameraPosition
        ) else {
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
            print("Failed to create camera input: \(error)")
            session.commitConfiguration()
            return
        }
        
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: outputQueue)
        
        if session.canAddOutput(output) {
            session.addOutput(output)
            
            if let connection = output.connection(with: .video) {
                connection.videoRotationAngle = 90
                if cameraPosition == .front {
                    connection.isVideoMirrored = true
                }
            }
        }
        
        session.commitConfiguration()
    }
    
    func startSession() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            
            if !self.session.isRunning {
                self.session.startRunning()
                DispatchQueue.main.async {
                    self.isSessionRunning = true
                }
            }
        }
    }
    
    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            
            if self.session.isRunning {
                self.session.stopRunning()
                DispatchQueue.main.async {
                    self.isSessionRunning = false
                }
            }
        }
    }
    
    // MARK: - Camera Switch
    
    func switchCamera() {
        sessionQueue.async { [weak self] in
            guard let self = self,
                  let currentInput = self.currentInput else { return }
            
            let newPosition: AVCaptureDevice.Position = self.cameraPosition == .front ? .back : .front
            
            guard let newDevice = AVCaptureDevice.default(
                .builtInWideAngleCamera,
                for: .video,
                position: newPosition
            ) else {
                return
            }
            
            do {
                let newInput = try AVCaptureDeviceInput(device: newDevice)
                
                self.session.beginConfiguration()
                self.session.removeInput(currentInput)
                
                if self.session.canAddInput(newInput) {
                    self.session.addInput(newInput)
                    self.currentInput = newInput
                    
                    if let output = self.session.outputs.first as? AVCaptureVideoDataOutput,
                       let connection = output.connection(with: .video) {
                        connection.videoRotationAngle = 90
                        connection.isVideoMirrored = newPosition == .front
                    }
                    
                    DispatchQueue.main.async {
                        self.cameraPosition = newPosition
                    }
                }
                
                self.session.commitConfiguration()
            } catch {
                print("Failed to switch camera: \(error)")
            }
        }
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        onFrameProcessed?(pixelBuffer)
    }
}
