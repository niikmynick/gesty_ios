//
//  gestyApp.swift
//  gesty
//
//  Created by Никита Кобик on 21.01.2026.
//

import SwiftUI
import SwiftData

@main
struct gestyApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            User.self,
            Unit.self,
            Lesson.self,
            LessonTask.self,
            Gesture.self,
            LessonProgress.self,
            Achievement.self,
            LeaderboardEntry.self,
            DailyActivity.self
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            SplashView()
        }
        .modelContainer(sharedModelContainer)
    }
}
