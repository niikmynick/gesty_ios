//
//  AppState.swift
//  gesty
//
//  Глобальное состояние приложения
//

import Foundation
import SwiftUI
import SwiftData
import Combine
import GameKit
import UIKit

@MainActor
final class AppState: ObservableObject {
    // Services
    @Published var userService: UserService?
    @Published var lessonService: LessonService?
    @Published var gestureService: GestureService?

    // State
    @Published var isOnboarded: Bool = false
    @Published var isLoading: Bool = true
    @Published var isAuthenticatingGameCenter: Bool = false
    @Published var isGameCenterAuthenticated: Bool = false
    @Published var isGuestModeEnabled: Bool = false
    @Published var gameCenterDisplayName: String?
    @Published var gameCenterAvatarData: Data?
    @Published var gameCenterErrorMessage: String?

    private var modelContext: ModelContext?
    private var isInitialized = false

    func initialize(with modelContext: ModelContext) {
        guard !isInitialized else { return }
        isInitialized = true

        self.modelContext = modelContext

        userService = UserService(modelContext: modelContext)
        lessonService = LessonService(modelContext: modelContext)
        gestureService = GestureService(modelContext: modelContext)

        isOnboarded = userService?.currentUser != nil
        isLoading = false

        if GKLocalPlayer.local.isAuthenticated {
            applyAuthenticatedGameCenterProfile()
        } else {
            authenticateGameCenter()
        }
    }

    // MARK: - Computed Properties

    var currentUser: User? {
        userService?.currentUser
    }

    var totalXP: Int {
        currentUser?.totalXP ?? 0
    }

    var currentStreak: Int {
        currentUser?.currentStreak ?? 0
    }

    var isStreakActive: Bool {
        userService?.isStreakActive ?? false
    }

    var dailyGoalXP: Int {
        currentUser?.dailyGoalXP ?? 50
    }

    var todayXP: Int {
        userService?.todayActivity?.xpEarned ?? 0
    }

    var dailyGoalProgress: Double {
        Double(todayXP) / Double(dailyGoalXP)
    }

    // MARK: - Actions

    func createUser(name: String) {
        _ = userService?.createUser(name: name)
        isOnboarded = true
        isGuestModeEnabled = false // Reset once onboarded correctly
    }

    func enableGuestMode() {
        isGuestModeEnabled = true
        isAuthenticatingGameCenter = false
    }

    func createLocalProfileIfNeeded() {
        guard currentUser == nil else { return }

        if GKLocalPlayer.local.isAuthenticated {
            _ = userService?.upsertUserFromGameCenter(
                playerID: GKLocalPlayer.local.gamePlayerID,
                displayName: GKLocalPlayer.local.displayName,
                avatarData: gameCenterAvatarData
            )
            isOnboarded = userService?.currentUser != nil
            return
        }

        createUser(name: "Ученик")
    }

    func addXP(_ amount: Int) {
        userService?.addXP(amount)
    }

    func completeLesson(_ lessonId: UUID, correctAnswers: Int, totalTasks: Int, earnedXP: Int) {
        if currentUser == nil {
            createLocalProfileIfNeeded()
        }

        guard let lessonService,
              let userId = currentUser?.id,
              let lesson = lessonService.units
                .flatMap({ lessonService.getLessons(for: $0) })
                .first(where: { $0.id == lessonId }) else {
            return
        }

        let isFormallyCompleted = lessonService.recordLessonResult(
            lesson: lesson,
            userId: userId,
            correctAnswers: correctAnswers,
            totalTasks: totalTasks
        )

        guard isFormallyCompleted else { return }

        userService?.completeLesson(lessonId, xpEarned: earnedXP)
        lessonService.checkAndUnlockNextContent(userId: userId)
    }

    func isLessonFormallyCompleted(_ lesson: Lesson) -> Bool {
        guard let userId = currentUser?.id else { return false }
        return lessonService?.getProgress(for: lesson, userId: userId)?.isFormallyCompleted ?? false
    }

    func lessonResult(for lesson: Lesson) -> (correct: Int, total: Int)? {
        guard let userId = currentUser?.id,
              let progress = lessonService?.getProgress(for: lesson, userId: userId),
              progress.isFormallyCompleted else {
            return nil
        }

        return (progress.correctAnswers, progress.totalTasks)
    }

    func resetProgressKeepingProfile() {
        guard let userService, let lessonService, let userId = currentUser?.id else { return }
        userService.resetProgressKeepingProfile()
        lessonService.resetProgress(for: userId)
        userService.syncProgressWithGameCenterIfAvailable()
    }

    func resetLessonsProgressOnly() {
        guard let userService, let lessonService, let userId = currentUser?.id else { return }
        userService.resetLessonProgressKeepingStats()
        lessonService.resetProgress(for: userId)
        userService.syncProgressWithGameCenterIfAvailable()
    }

    func wipeAllProgressAndReturnToOnboarding() {
        guard let userService, let lessonService, let userId = currentUser?.id else { return }

        lessonService.resetProgress(for: userId)
        _ = userService.deleteAllProgressAndProfile()
        isOnboarded = false
    }

    func signOutProfile() {
        userService?.signOutProfileKeepingCloudData()
        isOnboarded = false
    }

    func authenticateGameCenter() {
        guard !isAuthenticatingGameCenter else { return }

        isAuthenticatingGameCenter = true
        gameCenterErrorMessage = nil

        GKLocalPlayer.local.authenticateHandler = { [weak self] viewController, error in
            DispatchQueue.main.async {
                guard let self else { return }

                if let viewController {
                    self.presentGameCenterAuth(viewController)
                    return
                }

                self.isAuthenticatingGameCenter = false

                if let error {
                    self.isGameCenterAuthenticated = false
                    self.gameCenterErrorMessage = error.localizedDescription
                    return
                }

                if GKLocalPlayer.local.isAuthenticated {
                    self.applyAuthenticatedGameCenterProfile()
                } else {
                    self.isGameCenterAuthenticated = false
                }
            }
        }
    }

    // MARK: - Game Center

    private func applyAuthenticatedGameCenterProfile() {
        isGameCenterAuthenticated = true
        gameCenterDisplayName = GKLocalPlayer.local.displayName

        userService?.upsertUserFromGameCenter(
            playerID: GKLocalPlayer.local.gamePlayerID,
            displayName: GKLocalPlayer.local.displayName,
            avatarData: nil
        )
        isOnboarded = userService?.currentUser != nil

        GKLocalPlayer.local.loadPhoto(for: .small) { [weak self] image, _ in
            guard let self, let image, let data = image.pngData() else { return }

            DispatchQueue.main.async {
                self.gameCenterAvatarData = data
                self.userService?.upsertUserFromGameCenter(
                    playerID: GKLocalPlayer.local.gamePlayerID,
                    displayName: GKLocalPlayer.local.displayName,
                    avatarData: data
                )
                self.userService?.syncProgressWithGameCenterIfAvailable()
            }
        }
    }

    private func presentGameCenterAuth(_ viewController: UIViewController) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            // If we can't find a root view controller to present, we shouldn't stay in "authenticating" state forever
            isAuthenticatingGameCenter = false
            return
        }

        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        
        // Ensure we are not already presenting something
        if top.presentedViewController == nil {
            top.present(viewController, animated: true)
        } else {
            isAuthenticatingGameCenter = false
        }
    }
}
