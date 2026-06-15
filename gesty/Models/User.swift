import Foundation
import SwiftData

@Model
final class User {
    @Attribute(.unique) var id: UUID
    var name: String
    var email: String?
    var avatarName: String
    var avatarImageData: Data?
    var gameCenterPlayerID: String?
    var isGameCenterLinked: Bool
    
    var totalXP: Int
    var currentStreak: Int
    var longestStreak: Int
    var lastActivityDate: Date?
    
    var dailyGoalXP: Int
    var notificationsEnabled: Bool
    var preferredLearningTime: Date?
    
    var completedLessons: [UUID]
    var currentUnitId: UUID?
    var currentLessonId: UUID?
    
    var needsSync: Bool
    var lastSyncedAt: Date?
    var lastCloudSyncAt: Date?
    
    var createdAt: Date
    
    init(
        id: UUID = UUID(),
        name: String = "",
        email: String? = nil,
        avatarName: String = "person.circle.fill"
    ) {
        self.id = id
        self.name = name
        self.email = email
        self.avatarName = avatarName
        self.avatarImageData = nil
        self.gameCenterPlayerID = nil
        self.isGameCenterLinked = false
        self.totalXP = 0
        self.currentStreak = 0
        self.longestStreak = 0
        self.lastActivityDate = nil
        self.dailyGoalXP = 50
        self.notificationsEnabled = true
        self.preferredLearningTime = nil
        self.completedLessons = []
        self.currentUnitId = nil
        self.currentLessonId = nil
        self.needsSync = false
        self.lastSyncedAt = nil
        self.lastCloudSyncAt = nil
        self.createdAt = Date()
    }
    
    // MARK: - Computed Properties
    
    var isStreakActive: Bool {
        guard let lastActivity = lastActivityDate else { return false }
        let calendar = Calendar.current
        return calendar.isDateInToday(lastActivity) || calendar.isDateInYesterday(lastActivity)
    }
    
    // MARK: - Methods
    
    func addXP(_ amount: Int) {
        totalXP += amount
        updateStreak()
        needsSync = true
    }
    
    func updateStreak() {
        let calendar = Calendar.current
        let today = Date()
        
        if let lastActivity = lastActivityDate {
            if calendar.isDateInToday(lastActivity) {
                return
            } else if calendar.isDateInYesterday(lastActivity) {
                currentStreak += 1
            } else {
                currentStreak = 1
            }
        } else {
            currentStreak = 1
        }
        
        if currentStreak > longestStreak {
            longestStreak = currentStreak
        }
        
        lastActivityDate = today
    }
    
    func completeLesson(_ lessonId: UUID) {
        if !completedLessons.contains(lessonId) {
            completedLessons.append(lessonId)
            needsSync = true
        }
    }
}
