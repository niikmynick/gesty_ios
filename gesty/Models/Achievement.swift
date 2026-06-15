import Foundation
import SwiftData

// MARK: - Achievement Type

enum AchievementType: String, Codable {
    case streak             // Серия дней
    case totalXP            // Общий XP
    case lessonsCompleted   // Завершённые уроки
    case perfectLesson      // Урок без ошибок
    case firstGesture       // Первый жест
    case alphabetMaster     // Весь алфавит
    case weeklyGoal         // Недельная цель
}

// MARK: - Achievement

@Model
final class Achievement {
    @Attribute(.unique) var id: UUID
    var type: AchievementType
    var title: String
    var descriptionText: String
    var icon: String
    var requiredValue: Int
    var xpReward: Int
    var isUnlocked: Bool
    var unlockedAt: Date?
    
    init(
        id: UUID = UUID(),
        type: AchievementType,
        title: String,
        descriptionText: String,
        icon: String,
        requiredValue: Int,
        xpReward: Int = 50
    ) {
        self.id = id
        self.type = type
        self.title = title
        self.descriptionText = descriptionText
        self.icon = icon
        self.requiredValue = requiredValue
        self.xpReward = xpReward
        self.isUnlocked = false
        self.unlockedAt = nil
    }
    
    func unlock() {
        isUnlocked = true
        unlockedAt = Date()
    }
}

// MARK: - League

enum League: String, Codable, CaseIterable {
    case bronze = "bronze"
    case silver = "silver"
    case gold = "gold"
    case platinum = "platinum"
    case diamond = "diamond"
    case master = "master"
    
    var displayName: String {
        switch self {
        case .bronze: return "Бронза"
        case .silver: return "Серебро"
        case .gold: return "Золото"
        case .platinum: return "Платина"
        case .diamond: return "Алмаз"
        case .master: return "Мастер"
        }
    }
    
    var icon: String {
        switch self {
        case .bronze: return "shield.fill"
        case .silver: return "shield.fill"
        case .gold: return "shield.fill"
        case .platinum: return "crown.fill"
        case .diamond: return "diamond.fill"
        case .master: return "star.fill"
        }
    }
    
    var color: String {
        switch self {
        case .bronze: return "CD7F32"
        case .silver: return "C0C0C0"
        case .gold: return "FFD700"
        case .platinum: return "E5E4E2"
        case .diamond: return "B9F2FF"
        case .master: return "FF6B6B"
        }
    }
    
    var minXP: Int {
        switch self {
        case .bronze: return 0
        case .silver: return 500
        case .gold: return 1500
        case .platinum: return 3500
        case .diamond: return 7000
        case .master: return 15000
        }
    }
}

// MARK: - Leaderboard Entry

@Model
final class LeaderboardEntry {
    @Attribute(.unique) var id: UUID
    var userId: UUID
    var userName: String
    var avatarName: String
    var weeklyXP: Int
    var totalXP: Int
    var league: League
    var rank: Int
    var isCurrentUser: Bool
    
    // Для синхронизации
    var lastUpdated: Date
    
    init(
        id: UUID = UUID(),
        userId: UUID,
        userName: String,
        avatarName: String = "person.circle.fill",
        weeklyXP: Int = 0,
        totalXP: Int = 0,
        league: League = .bronze,
        rank: Int = 0,
        isCurrentUser: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.userName = userName
        self.avatarName = avatarName
        self.weeklyXP = weeklyXP
        self.totalXP = totalXP
        self.league = league
        self.rank = rank
        self.isCurrentUser = isCurrentUser
        self.lastUpdated = Date()
    }
}

// MARK: - Daily Activity

@Model
final class DailyActivity {
    @Attribute(.unique) var id: UUID
    var userId: UUID
    var date: Date
    var xpEarned: Int
    var lessonsCompleted: Int
    var minutesPracticed: Int
    var goalReached: Bool
    
    init(
        id: UUID = UUID(),
        userId: UUID,
        date: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.date = Calendar.current.startOfDay(for: date)
        self.xpEarned = 0
        self.lessonsCompleted = 0
        self.minutesPracticed = 0
        self.goalReached = false
    }
    
    func addXP(_ amount: Int, dailyGoal: Int) {
        xpEarned += amount
        if xpEarned >= dailyGoal {
            goalReached = true
        }
    }
}
