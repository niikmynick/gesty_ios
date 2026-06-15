//
//  MainView.swift
//  gesty
//
//  Created by Никита Кобик on 14.02.2026.
//

import SwiftUI

struct MainView: View {
    @EnvironmentObject var appState: AppState
    @State private var showLessonSession = false
    @State private var selectedLesson: Lesson?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: GestySpacing.lg) {
                    // Header с приветствием
                    headerSection
                    
                    // Статистика
                    statsSection
                    
                    // Дневная цель
                    dailyGoalSection
                    
                    // Быстрый старт
                    quickStartSection
                    
                    // Streak Card
                    streakSection
                }
                .padding(.horizontal, GestySpacing.md)
                .padding(.top, GestySpacing.sm)
                .padding(.bottom, GestySpacing.xxl)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(item: $selectedLesson) { lesson in
                LessonSessionView(lesson: lesson, lessonService: appState.lessonService!)
                    .environmentObject(appState)
            }
        }
    }
    
    // MARK: - Header
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: GestySpacing.xs) {
            Text(greetingText)
                .font(GestyTypography.title2)
                .foregroundColor(GestyColors.textSecondary)
            
            Text(appState.currentUser?.name ?? "Ученик")
                .font(GestyTypography.largeTitle)
                .foregroundColor(GestyColors.textPrimary)
        }
        .padding(.top, GestySpacing.sm)
    }
    
    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 6..<12: return "Доброе утро,"
        case 12..<18: return "Добрый день,"
        case 18..<23: return "Добрый вечер,"
        default: return "Доброй ночи,"
        }
    }
    
    // MARK: - Stats
    
    private var statsSection: some View {
        HStack(spacing: GestySpacing.sm) {
            GestyStatCard(
                icon: "bolt.fill",
                value: "\(appState.totalXP)",
                label: "Всего XP",
                color: GestyColors.xp
            )
            
            GestyStatCard(
                icon: "flame.fill",
                value: "\(appState.currentStreak)",
                label: "Streak",
                color: GestyColors.streak
            )
            
            GestyStatCard(
                icon: "checkmark.circle.fill",
                value: "\(appState.currentUser?.completedLessons.count ?? 0)",
                label: "Уроков",
                color: GestyColors.success
            )
        }
    }
    
    // MARK: - Daily Goal
    
    private var dailyGoalSection: some View {
        GestyXPCard(
            currentXP: appState.todayXP,
            dailyGoal: appState.dailyGoalXP
        )
    }
    
    // MARK: - Quick Start
    
    private var quickStartSection: some View {
        GestyCard {
            VStack(alignment: .leading, spacing: GestySpacing.md) {
                HStack {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(GestyColors.success)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Продолжить обучение")
                            .font(GestyTypography.bodyBold)
                            .foregroundColor(GestyColors.textPrimary)
                        
                        Text(nextLessonTitle)
                            .font(GestyTypography.caption)
                            .foregroundColor(GestyColors.textSecondary)
                    }
                    
                    Spacer()
                }
                
                GestyPrimaryButton("Начать урок", icon: "arrow.right") {
                    startNextLesson()
                }
            }
        }
    }
    
    private var nextLessonTitle: String {
        if let lesson = findNextLesson() {
            return lesson.title
        }
        return "Начните первый урок"
    }
    
    // MARK: - Streak
    
    private var streakSection: some View {
        GestyStreakCard(
            streak: appState.currentStreak,
            isActive: appState.isStreakActive
        )
    }
    
    // MARK: - Helpers
    
    private func findNextLesson() -> Lesson? {
        guard let lessonService = appState.lessonService else { return nil }
        
        for unit in lessonService.units where unit.isUnlocked {
            let lessons = lessonService.getLessons(for: unit)
            for lesson in lessons {
                if let userId = appState.currentUser?.id,
                   let progress = lessonService.getProgress(for: lesson, userId: userId) {
                    if !progress.isFormallyCompleted {
                        return lesson
                    }
                } else {
                    return lesson
                }
            }
        }
        
        return lessonService.units.first?.lessons.first
    }
    
    private func startNextLesson() {
        if let lesson = findNextLesson() {
            selectedLesson = lesson
        }
    }
}

#Preview {
    MainView()
        .environmentObject(AppState())
}
