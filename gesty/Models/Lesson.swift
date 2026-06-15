import Foundation
import SwiftData

// MARK: - Unit

@Model
final class Unit {
    @Attribute(.unique) var id: UUID
    var title: String
    var subtitle: String
    var icon: String
    var orderIndex: Int
    var isUnlocked: Bool
    
    @Relationship(deleteRule: .cascade) var lessons: [Lesson]
    
    init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        icon: String = "hand.raised",
        orderIndex: Int,
        isUnlocked: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.orderIndex = orderIndex
        self.isUnlocked = isUnlocked
        self.lessons = []
    }
}

// MARK: - Lesson

@Model
final class Lesson {
    @Attribute(.unique) var id: UUID
    var title: String
    var subtitle: String
    var orderIndex: Int
    var xpReward: Int
    var estimatedMinutes: Int
    
    var unit: Unit?
    @Relationship(deleteRule: .cascade) var tasks: [LessonTask]
    
    init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        orderIndex: Int,
        xpReward: Int = 15,
        estimatedMinutes: Int = 5
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.orderIndex = orderIndex
        self.xpReward = xpReward
        self.estimatedMinutes = estimatedMinutes
        self.tasks = []
    }

    var lessonMode: LessonMode {
        let actionableTasks = tasks.filter { $0.taskType != .theory }
        guard !actionableTasks.isEmpty else { return .mixed }

        let cameraTasks = actionableTasks.filter { $0.taskType == .gestureCamera }.count
        if cameraTasks == 0 {
            return .noCamera
        }

        let cameraRatio = Double(cameraTasks) / Double(actionableTasks.count)
        return cameraRatio >= 0.6 ? .cameraFocused : .mixed
    }
}

// MARK: - Task Type

enum TaskType: String, Codable {
    case gestureCamera       // Показать жест на камеру
    case gestureToMeaning    // Выбрать значение жеста (видео → текст)
    case meaningToGesture    // Выбрать жест по значению (текст → картинки)
    case matchPairs          // Сопоставить пары
    case fillBlank           // Заполнить пропуск
    case theory              // Теоретический блок
}

enum LessonMode: String, Codable {
    case noCamera
    case cameraFocused
    case mixed
}

// MARK: - Lesson Task

@Model
final class LessonTask {
    @Attribute(.unique) var id: UUID
    var taskType: TaskType
    var orderIndex: Int
    var xpReward: Int
    
    var promptText: String
    var correctAnswer: String
    
    var options: [String]
    
    var gestureId: String?
    var gestureImageName: String?
    var gestureVideoURL: String?
    
    var theoryContent: String?
    
    var lesson: Lesson?
    
    init(
        id: UUID = UUID(),
        taskType: TaskType,
        orderIndex: Int,
        xpReward: Int = 10,
        promptText: String,
        correctAnswer: String,
        options: [String] = [],
        gestureId: String? = nil,
        gestureImageName: String? = nil,
        gestureVideoURL: String? = nil,
        theoryContent: String? = nil
    ) {
        self.id = id
        self.taskType = taskType
        self.orderIndex = orderIndex
        self.xpReward = xpReward
        self.promptText = promptText
        self.correctAnswer = correctAnswer
        self.options = options
        self.gestureId = gestureId
        self.gestureImageName = gestureImageName
        self.gestureVideoURL = gestureVideoURL
        self.theoryContent = theoryContent
    }
}

// MARK: - Gesture Type

enum GestureType: String, Codable {
    case `static`
    case dynamic
}

// MARK: - Gesture

@Model
final class Gesture {
    @Attribute(.unique) var id: UUID
    var label: String
    var meaning: String
    var category: String
    var gestureType: GestureType
    var imageName: String?
    var videoURL: String?
    var gestureDescription: String?
    
    init(
        id: UUID = UUID(),
        label: String,
        meaning: String,
        category: String,
        gestureType: GestureType = .static,
        imageName: String? = nil,
        videoURL: String? = nil,
        gestureDescription: String? = nil
    ) {
        self.id = id
        self.label = label
        self.meaning = meaning
        self.category = category
        self.gestureType = gestureType
        self.imageName = imageName
        self.videoURL = videoURL
        self.gestureDescription = gestureDescription
    }
}

// MARK: - User Progress 

@Model
final class LessonProgress {
    @Attribute(.unique) var id: UUID
    var lessonId: UUID
    var userId: UUID
    var completedTasks: [UUID]
    var earnedXP: Int
    var startedAt: Date
    var completedAt: Date?
    var attemptsCount: Int
    var correctAnswers: Int
    var totalTasks: Int
    
    init(
        id: UUID = UUID(),
        lessonId: UUID,
        userId: UUID
    ) {
        self.id = id
        self.lessonId = lessonId
        self.userId = userId
        self.completedTasks = []
        self.earnedXP = 0
        self.startedAt = Date()
        self.completedAt = nil
        self.attemptsCount = 0
        self.correctAnswers = 0
        self.totalTasks = 0
    }
    
    var isCompleted: Bool {
        completedAt != nil
    }

    var accuracy: Double {
        guard totalTasks > 0 else { return 0 }
        return Double(correctAnswers) / Double(totalTasks)
    }

    var isFormallyCompleted: Bool {
        guard isCompleted else { return false }
        if totalTasks == 0 { return true }
        return accuracy >= 0.6
    }
    
    func completeTask(_ taskId: UUID, xp: Int) {
        if !completedTasks.contains(taskId) {
            completedTasks.append(taskId)
            earnedXP += xp
        }
    }
    
    func complete() {
        completedAt = Date()
    }

    func complete(correctAnswers: Int, totalTasks: Int) {
        self.correctAnswers = max(0, correctAnswers)
        self.totalTasks = max(0, totalTasks)
        self.completedAt = Date()
    }
}
