//
//  UserService.swift
//  gesty
//
//  Сервис управления пользователем
//

import Foundation
import SwiftData
import Combine
import GameKit

@MainActor
final class UserService: ObservableObject {
    struct DailyActivityPoint: Identifiable {
        let date: Date
        let xp: Int
        let lessons: Int

        var id: Date { date }
    }

    private struct CloudProgressPayload: Codable {
        var playerID: String
        var totalXP: Int
        var currentStreak: Int
        var longestStreak: Int
        var completedLessons: [UUID]
        var dailyGoalXP: Int
        var notificationsEnabled: Bool
        var lastActivityDate: Date?
        var updatedAt: Date
    }

    private let modelContext: ModelContext
    private let savedGameName = "gesty_progress_v1"
    private let leaderboardID = "gesty_total_xp"

    @Published var currentUser: User?
    @Published var todayActivity: DailyActivity?

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadCurrentUser()
    }

    // MARK: - User Management

    func loadCurrentUser() {
        let descriptor = FetchDescriptor<User>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )

        do {
            let users = try modelContext.fetch(descriptor)
            if let user = users.first {
                currentUser = user
                loadTodayActivity(for: user)
            }
        } catch {
            print("Failed to fetch user: \(error)")
        }
    }

    func createUser(name: String) -> User {
        let user = User(name: name)
        modelContext.insert(user)

        do {
            try modelContext.save()
            currentUser = user
            createTodayActivity(for: user)
        } catch {
            print("Failed to create user: \(error)")
        }

        return user
    }

    @discardableResult
    func upsertUserFromGameCenter(playerID: String, displayName: String, avatarData: Data?) -> User {
        let descriptor = FetchDescriptor<User>()
        let users = (try? modelContext.fetch(descriptor)) ?? []

        let user: User
        if let matched = users.first(where: { $0.gameCenterPlayerID == playerID }) {
            user = matched
        } else if let currentUser {
            user = currentUser
        } else {
            user = User(name: displayName)
            modelContext.insert(user)
        }

        user.name = displayName
        user.gameCenterPlayerID = playerID
        user.isGameCenterLinked = true
        if let avatarData {
            user.avatarImageData = avatarData
        }

        currentUser = user
        saveContext()
        submitLeaderboardScoreIfAvailable(user.totalXP)
        return user
    }

    func updateUserName(_ name: String) {
        currentUser?.name = name
        saveContext()
    }

    // MARK: - XP & Progress

    func addXP(_ amount: Int) {
        guard let user = currentUser else { return }
        let normalizedAmount = normalizeToNearestFive(amount)
        user.addXP(normalizedAmount)

        todayActivity?.addXP(normalizedAmount, dailyGoal: user.dailyGoalXP)

        saveContext()
        submitLeaderboardScoreIfAvailable(user.totalXP)
        syncProgressWithGameCenterIfAvailable()
    }

    func completeLesson(_ lessonId: UUID, xpEarned: Int) {
        guard let user = currentUser else { return }

        user.completeLesson(lessonId)
        addXP(xpEarned)

        todayActivity?.lessonsCompleted += 1

        saveContext()
        syncProgressWithGameCenterIfAvailable()
    }

    func resetProgressKeepingProfile() {
        guard let user = currentUser else { return }

        user.totalXP = 0
        user.currentStreak = 0
        user.longestStreak = 0
        user.lastActivityDate = nil
        user.completedLessons.removeAll()
        user.currentUnitId = nil
        user.currentLessonId = nil
        user.needsSync = true

        let descriptor = FetchDescriptor<DailyActivity>()
        do {
            let activities = try modelContext.fetch(descriptor)
            activities
                .filter { $0.userId == user.id }
                .forEach { modelContext.delete($0) }
        } catch {
            print("Failed to reset daily activities: \(error)")
        }

        todayActivity = nil
        createTodayActivity(for: user)
        saveContext()
        syncProgressWithGameCenterIfAvailable()
    }

    func resetLessonProgressKeepingStats() {
        guard let user = currentUser else { return }

        user.completedLessons.removeAll()
        user.currentUnitId = nil
        user.currentLessonId = nil
        user.needsSync = true

        saveContext()
        syncProgressWithGameCenterIfAvailable()
    }

    @discardableResult
    func deleteAllProgressAndProfile() -> UUID? {
        guard let user = currentUser else { return nil }

        let userId = user.id
        let playerID = user.gameCenterPlayerID

        if let playerID {
            clearCloudProgressIfAvailable(playerID: playerID)
        }

        deleteLocalProfile(user: user)
        return userId
    }

    func signOutProfileKeepingCloudData() {
        guard let user = currentUser else { return }
        deleteLocalProfile(user: user)
    }

    func syncProgressWithGameCenterIfAvailable() {
        guard let user = currentUser,
              let playerID = user.gameCenterPlayerID,
              GKLocalPlayer.local.isAuthenticated,
              GKLocalPlayer.local.gamePlayerID == playerID else {
            return
        }

        Task { @MainActor in
            await pullProgressFromCloudIfNeeded(for: user)
            await pushProgressToCloud(for: user)
        }
    }

    // MARK: - Daily Activity

    func fetchLast7DaysActivity(userId: UUID) -> [DailyActivityPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        guard let startDate = calendar.date(byAdding: .day, value: -6, to: today) else {
            return []
        }

        let descriptor = FetchDescriptor<DailyActivity>(
            sortBy: [SortDescriptor(\.date, order: .forward)]
        )

        do {
            let allActivities = try modelContext.fetch(descriptor)
            let userActivities = allActivities.filter { activity in
                activity.userId == userId && activity.date >= startDate && activity.date <= today
            }

            let activitiesByDay = Dictionary(uniqueKeysWithValues: userActivities.map {
                (calendar.startOfDay(for: $0.date), $0)
            })

            return (0...6).compactMap { offset -> DailyActivityPoint? in
                guard let date = calendar.date(byAdding: .day, value: -6 + offset, to: today) else {
                    return nil
                }

                let normalizedDate = calendar.startOfDay(for: date)
                if let activity = activitiesByDay[normalizedDate] {
                    return DailyActivityPoint(
                        date: normalizedDate,
                        xp: activity.xpEarned,
                        lessons: activity.lessonsCompleted
                    )
                }

                return DailyActivityPoint(date: normalizedDate, xp: 0, lessons: 0)
            }
        } catch {
            print("Failed to fetch weekly activity: \(error)")
            return []
        }
    }

    private func loadTodayActivity(for user: User) {
        let today = Calendar.current.startOfDay(for: Date())
        let userId = user.id

        let descriptor = FetchDescriptor<DailyActivity>()

        do {
            let activities = try modelContext.fetch(descriptor)
            if let activity = activities.first(where: { $0.userId == userId && $0.date == today }) {
                todayActivity = activity
            } else {
                createTodayActivity(for: user)
            }
        } catch {
            print("Failed to fetch daily activity: \(error)")
            createTodayActivity(for: user)
        }
    }

    private func createTodayActivity(for user: User) {
        let activity = DailyActivity(userId: user.id)
        modelContext.insert(activity)
        todayActivity = activity
        saveContext()
    }

    // MARK: - Streak

    var isStreakActive: Bool {
        currentUser?.isStreakActive ?? false
    }

    var currentStreak: Int {
        currentUser?.currentStreak ?? 0
    }

    // MARK: - Settings

    func setDailyGoal(_ goal: Int) {
        currentUser?.dailyGoalXP = goal
        saveContext()
        syncProgressWithGameCenterIfAvailable()
    }

    func setNotificationsEnabled(_ enabled: Bool) {
        currentUser?.notificationsEnabled = enabled
        saveContext()
        syncProgressWithGameCenterIfAvailable()
    }

    // MARK: - Private

    private func buildCloudPayload(for user: User) -> CloudProgressPayload {
        CloudProgressPayload(
            playerID: user.gameCenterPlayerID ?? "",
            totalXP: user.totalXP,
            currentStreak: user.currentStreak,
            longestStreak: user.longestStreak,
            completedLessons: user.completedLessons,
            dailyGoalXP: user.dailyGoalXP,
            notificationsEnabled: user.notificationsEnabled,
            lastActivityDate: user.lastActivityDate,
            updatedAt: Date()
        )
    }

    private func applyCloudPayload(_ payload: CloudProgressPayload, to user: User) {
        user.totalXP = payload.totalXP
        user.currentStreak = payload.currentStreak
        user.longestStreak = payload.longestStreak
        user.completedLessons = payload.completedLessons
        user.dailyGoalXP = payload.dailyGoalXP
        user.notificationsEnabled = payload.notificationsEnabled
        user.lastActivityDate = payload.lastActivityDate
        user.lastCloudSyncAt = payload.updatedAt
        saveContext()
    }

    private func pushProgressToCloud(for user: User) async {
        let payload = buildCloudPayload(for: user)
        guard let data = try? JSONEncoder().encode(payload) else { return }

        do {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                GKLocalPlayer.local.saveGameData(data, withName: savedGameName) { _, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume()
                    }
                }
            }

            user.lastCloudSyncAt = Date()
            user.needsSync = false
            saveContext()
        } catch {
            user.needsSync = true
            saveContext()
        }
    }

    private func pullProgressFromCloudIfNeeded(for user: User) async {
        do {
            let savedGames: [GKSavedGame] = try await withCheckedThrowingContinuation { continuation in
                GKLocalPlayer.local.fetchSavedGames { games, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: games ?? [])
                    }
                }
            }

            guard let game = savedGames.first(where: { $0.name == savedGameName }) else { return }

            let data: Data = try await withCheckedThrowingContinuation { continuation in
                game.loadData { data, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: data ?? Data())
                    }
                }
            }

            guard !data.isEmpty,
                  let payload = try? JSONDecoder().decode(CloudProgressPayload.self, from: data) else {
                return
            }

            let localDate = user.lastCloudSyncAt ?? .distantPast
            if payload.updatedAt > localDate {
                applyCloudPayload(payload, to: user)
            }
        } catch {
            user.needsSync = true
            saveContext()
        }
    }

    private func submitLeaderboardScoreIfAvailable(_ score: Int) {
        guard let user = currentUser,
              let playerID = user.gameCenterPlayerID,
              GKLocalPlayer.local.isAuthenticated,
              GKLocalPlayer.local.gamePlayerID == playerID else {
            return
        }

        submitLeaderboardScore(score, playerID: playerID)
    }

    private func submitLeaderboardScore(_ score: Int, playerID: String) {
        guard GKLocalPlayer.local.isAuthenticated,
              GKLocalPlayer.local.gamePlayerID == playerID else {
            return
        }

        GKLeaderboard.submitScore(
            score,
            context: 0,
            player: GKLocalPlayer.local,
            leaderboardIDs: [leaderboardID]
        ) { error in
            if let error {
                print("Failed to submit leaderboard score: \(error)")
            }
        }
    }

    private func clearCloudProgressIfAvailable(playerID: String) {
        guard GKLocalPlayer.local.isAuthenticated,
              GKLocalPlayer.local.gamePlayerID == playerID else {
            return
        }

        Task { @MainActor in
            do {
                try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                    GKLocalPlayer.local.deleteSavedGames(withName: savedGameName) { error in
                        if let error {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume()
                        }
                    }
                }
            } catch {
                print("Failed to delete cloud progress: \(error)")
            }

            // Best effort: пытаемся отправить 0, но поведение зависит от типа leaderboard.
            submitLeaderboardScore(0, playerID: playerID)
        }
    }

    private func normalizeToNearestFive(_ amount: Int) -> Int {
        Int((Double(amount) / 5.0).rounded()) * 5
    }

    private func deleteLocalProfile(user: User) {
        let descriptor = FetchDescriptor<DailyActivity>()
        do {
            let activities = try modelContext.fetch(descriptor)
            activities
                .filter { $0.userId == user.id }
                .forEach { modelContext.delete($0) }
        } catch {
            print("Failed to delete daily activities: \(error)")
        }

        modelContext.delete(user)
        currentUser = nil
        todayActivity = nil
        saveContext()
    }

    private func saveContext() {
        do {
            try modelContext.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }
}
