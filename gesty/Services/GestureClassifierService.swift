//
//  GestureClassifierService.swift
//  gesty
//
//  Унифицированный сервис для выбора ML-модели по типу жеста
//

import Foundation
import Vision

final class GestureClassifierService {

    private var _staticService: GestureInferenceService?
    private var _dynamicService: DynamicGestureInferenceService?

    private var staticService: GestureInferenceService {
        if _staticService == nil {
            _staticService = GestureInferenceService()
        }
        return _staticService!
    }

    private var dynamicService: DynamicGestureInferenceService {
        if _dynamicService == nil {
            _dynamicService = DynamicGestureInferenceService()
        }
        return _dynamicService!
    }

    func classify(_ observation: VNHumanHandPoseObservation, gestureType: GestureType, expectedLabel: String?, normalize: (String, String) -> Bool) -> String? {
        print("[GestureClassifier] gestureType=\(gestureType)")
        switch gestureType {
        case .static:
            return staticService.predict(from: observation)
        case .dynamic:
            dynamicService.addFrame(observation)
            guard let prediction = dynamicService.predict() else { return nil }
            if let expected = expectedLabel, !normalize(prediction, expected) {
                dynamicService.reset()
                return nil
            }
            return prediction
        }
    }

    func reset(gestureType: GestureType) {
        if gestureType == .dynamic {
            dynamicService.reset()
        }
    }

    func isDynamicBufferFull(gestureType: GestureType) -> Bool {
        gestureType == .dynamic && dynamicService.isBufferFull
    }
}