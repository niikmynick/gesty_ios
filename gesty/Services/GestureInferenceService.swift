import Foundation
import Vision
import CoreML

final class GestureInferenceService {

    private let model: GestyHandPoseClassifier

    init() {
        do {
            model = try GestyHandPoseClassifier(configuration: MLModelConfiguration())
        } catch {
            fatalError("Не удалось загрузить HandPose модель: \(error)")
        }
    }

    func predict(from observation: VNHumanHandPoseObservation) -> String? {
        do {
            let multiArray = try observation.keypointsMultiArray()

            let prediction = try model.prediction(poses: multiArray)
            return prediction.label
        } catch {
            print("[GestureInference] Error: \(error)")
            return nil
        }
    }
}
