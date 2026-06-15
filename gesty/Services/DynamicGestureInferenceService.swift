//
//  DynamicGestureInferenceService.swift
//  gesty
//
//  Сервис для распознавания динамических жестов на основе видеопоследовательности
//

import Foundation
import Vision
import CoreML

final class DynamicGestureInferenceService {

    private let model: GestyHandActionClassifier
    private var frameBuffer: [MLMultiArray] = []
    private let bufferSize: Int

    init(bufferSize: Int = 60) {
        self.bufferSize = bufferSize
        do {
            model = try GestyHandActionClassifier(configuration: MLModelConfiguration())
        } catch {
            fatalError("Не удалось загрузить GestyHandActionClassifier: \(error)")
        }
    }

    var isBufferFull: Bool {
        frameBuffer.count >= bufferSize
    }

    func addFrame(_ observation: VNHumanHandPoseObservation) {
        do {
            let multiArray = try observation.keypointsMultiArray()
            frameBuffer.append(multiArray)

            if frameBuffer.count > bufferSize {
                frameBuffer.removeFirst()
            }
            print("[DynamicGesture] Buffer: \(frameBuffer.count)/\(bufferSize)")
        } catch {
            print("[DynamicGesture] Error getting keypoints: \(error)")
        }
    }

    func predict() -> String? {
        guard isBufferFull else { return nil }

        do {
            let inputArray = try buildInputArray()
            print("[DynamicGesture] Running prediction with \(bufferSize) frames")
            let prediction = try model.prediction(poses: inputArray)
            print("[DynamicGesture] Predicted: \(prediction.label)")
            return prediction.label
        } catch {
            print("[DynamicGesture] Prediction error: \(error)")
            return nil
        }
    }

    func reset() {
        frameBuffer.removeAll()
    }

    private func buildInputArray() throws -> MLMultiArray {
        let inputArray = try MLMultiArray(shape: [NSNumber(value: bufferSize), 3, 21], dataType: .float32)

        for (frameIndex, frame) in frameBuffer.enumerated() {
            for dim in 0..<3 {
                for keypoint in 0..<21 {
                    let destIndex = (frameIndex * 3 + dim) * 21 + keypoint
                    inputArray[destIndex] = frame[dim * 21 + keypoint]
                }
            }
        }

        return inputArray
    }
}