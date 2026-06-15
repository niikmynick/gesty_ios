//
//  CameraViewModel.swift
//  gesty
//
//  ViewModel для камеры с распознаванием жестов
//

import Foundation
import AVFoundation
import Vision
import Combine

@MainActor
final class CameraViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var predictedGesture: String = ""
    @Published var confidence: Float = 0.0
    @Published var isProcessing: Bool = false
    @Published var errorMessage: String?
    
    // MARK: - Services
    
    let cameraService = CameraService()
    private let gestureService = GestureInferenceService()
    
    // MARK: - Private Properties
    
    private let handPoseRequest = VNDetectHumanHandPoseRequest()
    private var cancellables = Set<AnyCancellable>()
    
    // Throttle predictions to avoid overwhelming the UI
    private var lastPredictionTime: Date = .distantPast
    private let predictionThrottleInterval: TimeInterval = 0.1
    
    // MARK: - Initialization
    
    init() {
        setupCameraCallback()
    }
    
    // MARK: - Setup
    
    private func setupCameraCallback() {
        cameraService.onFrameProcessed = { [weak self] pixelBuffer in
            self?.processFrame(pixelBuffer)
        }
    }
    
    // MARK: - Camera Control
    
    func startCamera() {
        cameraService.configureSession()
        cameraService.startSession()
    }
    
    func stopCamera() {
        cameraService.stopSession()
    }
    
    func switchCamera() {
        cameraService.switchCamera()
    }
    
    // MARK: - Frame Processing
    
    private func processFrame(_ pixelBuffer: CVPixelBuffer) {
        // Throttle predictions
        let now = Date()
        guard now.timeIntervalSince(lastPredictionTime) >= predictionThrottleInterval else { return }
        lastPredictionTime = now
        
        let handler = VNImageRequestHandler(
            cvPixelBuffer: pixelBuffer,
            orientation: .up,
            options: [:]
        )
        
        do {
            try handler.perform([handPoseRequest])
            
            guard let observation = handPoseRequest.results?.first else {
                DispatchQueue.main.async { [weak self] in
                    self?.predictedGesture = ""
                    self?.confidence = 0.0
                }
                return
            }
            
            if let gesture = gestureService.predict(from: observation) {
                DispatchQueue.main.async { [weak self] in
                    self?.predictedGesture = gesture
                    self?.confidence = observation.confidence
                }
            }
        } catch {
            DispatchQueue.main.async { [weak self] in
                self?.errorMessage = "Ошибка обработки: \(error.localizedDescription)"
            }
        }
    }
    
    // MARK: - Cleanup
    
    func cleanup() {
        stopCamera()
        cancellables.removeAll()
    }
}
