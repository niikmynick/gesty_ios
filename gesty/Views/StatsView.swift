import SwiftUI
import GameKit
import UIKit

struct StatsView: View {
    @EnvironmentObject var appState: AppState
    @State private var weeklyActivity: [UserService.DailyActivityPoint] = []
    @State private var selectedLesson: Lesson?
    @State private var showLeaderboardSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: GestySpacing.lg) {
                    headlineCard
                    leaderboardCard
                    statsGrid
                    GestyXPCard(currentXP: appState.todayXP, dailyGoal: appState.dailyGoalXP)
                    weeklyActivityCard
                    learningProgressCard
                    nextLessonCard
                }
                .padding(.horizontal, GestySpacing.md)
                .padding(.vertical, GestySpacing.lg)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Прогресс")
            .navigationBarTitleDisplayMode(.large)
            .onAppear(perform: refreshWeeklyActivity)
            .onChange(of: appState.todayXP) { _, _ in
                refreshWeeklyActivity()
            }
            .fullScreenCover(item: $selectedLesson) { lesson in
                LessonSessionView(lesson: lesson, lessonService: appState.lessonService!)
                    .environmentObject(appState)
            }
            .sheet(isPresented: $showLeaderboardSheet) {
                GameCenterLeaderboardSheet()
            }
        }
    }

    // MARK: - Sections

    private var headlineCard: some View {
        GestyCard {
            HStack(spacing: GestySpacing.md) {
                ZStack {
                    Circle()
                        .fill(GestyColors.success.opacity(0.2))
                        .frame(width: 64, height: 64)

                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 28))
                        .foregroundColor(GestyColors.success)
                }

                VStack(alignment: .leading, spacing: GestySpacing.xxs) {
                    Text("Прогресс обучения")
                        .font(GestyTypography.title2)
                        .foregroundColor(GestyColors.textPrimary)

                    Text("Все данные хранятся на устройстве и доступны офлайн")
                        .font(GestyTypography.caption)
                        .foregroundColor(GestyColors.textSecondary)
                }

                Spacer()
            }
        }
    }

    private var leaderboardCard: some View {
        Button {
            showLeaderboardSheet = true
        } label: {
            GestyCard {
                HStack(spacing: GestySpacing.sm) {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 24))
                        .foregroundColor(GestyColors.warning)

                    VStack(alignment: .leading, spacing: GestySpacing.xxs) {
                        Text("Рейтинг")
                            .font(GestyTypography.bodyBold)
                            .foregroundColor(GestyColors.textPrimary)

                        Text("Сравните свой прогресс с другими")
                            .font(GestyTypography.caption)
                            .foregroundColor(GestyColors.textSecondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(GestyColors.textTertiary)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: GestySpacing.sm) {
            GestyStatCard(
                icon: "bolt.fill",
                value: "\(appState.totalXP)",
                label: "Всего XP",
                color: GestyColors.xp
            )

            GestyStatCard(
                icon: "flame.fill",
                value: "\(appState.currentStreak)",
                label: "Текущая серия",
                color: GestyColors.streak
            )

            GestyStatCard(
                icon: "trophy.fill",
                value: "\(appState.currentUser?.longestStreak ?? 0)",
                label: "Лучшая серия",
                color: GestyColors.warning
            )

            GestyStatCard(
                icon: "checkmark.circle.fill",
                value: "\(completedLessons)",
                label: "Пройдено уроков",
                color: GestyColors.success
            )
        }
    }

    private var learningProgressCard: some View {
        GestyCard {
            VStack(alignment: .leading, spacing: GestySpacing.sm) {
                HStack {
                    Text("Прогресс курса")
                        .font(GestyTypography.bodyBold)
                        .foregroundColor(GestyColors.textPrimary)
                    Spacer()
                    Text("\(completionPercent)%")
                        .font(GestyTypography.bodyBold)
                        .foregroundColor(GestyColors.success)
                }

                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.gray.opacity(0.15))
                            .frame(height: 12)

                        RoundedRectangle(cornerRadius: 6)
                            .fill(GestyColors.primaryGradient)
                            .frame(width: geometry.size.width * completionProgress, height: 12)
                    }
                }
                .frame(height: 12)

                HStack {
                    Text("Уроки: \(completedLessons)/\(totalLessons)")
                        .font(GestyTypography.caption)
                        .foregroundColor(GestyColors.textSecondary)

                    Spacer()

                    Text("Разделы: \(unlockedUnits)/\(totalUnits)")
                        .font(GestyTypography.caption)
                        .foregroundColor(GestyColors.textSecondary)
                }
            }
        }
    }

    private var weeklyActivityCard: some View {
        GestyCard {
            VStack(alignment: .leading, spacing: GestySpacing.sm) {
                HStack {
                    Text("Активность за 7 дней")
                        .font(GestyTypography.bodyBold)
                        .foregroundColor(GestyColors.textPrimary)
                    Spacer()
                    Text("\(weekTotalXP) XP")
                        .font(GestyTypography.captionBold)
                        .foregroundColor(GestyColors.xp)
                }

                HStack(alignment: .bottom, spacing: GestySpacing.xs) {
                    ForEach(weeklyActivity) { point in
                        VStack(spacing: GestySpacing.xxs) {
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(point.xp > 0 ? GestyColors.xpGradient : LinearGradient(colors: [Color.gray.opacity(0.2), Color.gray.opacity(0.2)], startPoint: .top, endPoint: .bottom))
                                .frame(height: max(8, 8 + 72 * normalizedValue(for: point)))

                            Text(dayLabel(for: point.date))
                                .font(GestyTypography.caption)
                                .foregroundColor(isToday(point.date) ? GestyColors.success : GestyColors.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                if !weeklyActivity.isEmpty {
                    Text("Уроков за неделю: \(weekLessonsCompleted)")
                        .font(GestyTypography.caption)
                        .foregroundColor(GestyColors.textSecondary)
                }
            }
        }
    }

    private var nextLessonCard: some View {
        Button {
            guard let lesson = nextLesson else { return }
            selectedLesson = lesson
        } label: {
            GestyCard {
                HStack(spacing: GestySpacing.sm) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(GestyColors.xp)

                    VStack(alignment: .leading, spacing: GestySpacing.xxs) {
                        Text("Следующий шаг")
                            .font(GestyTypography.caption)
                            .foregroundColor(GestyColors.textSecondary)

                        Text(nextLessonTitle)
                            .font(GestyTypography.bodyBold)
                            .foregroundColor(GestyColors.textPrimary)
                            .lineLimit(2)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(GestyColors.textTertiary)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(nextLesson == nil)
    }

    // MARK: - Derived Metrics

    private var completedLessons: Int {
        appState.currentUser?.completedLessons.count ?? 0
    }

    private var totalLessons: Int {
        appState.lessonService?.units.reduce(0) { total, unit in
            total + unit.lessons.count
        } ?? 0
    }

    private var completionProgress: Double {
        guard totalLessons > 0 else { return 0 }
        let rawProgress = Double(completedLessons) / Double(totalLessons)
        return min(max(rawProgress, 0), 1)
    }

    private var completionPercent: Int {
        Int((completionProgress * 100).rounded())
    }

    private var totalUnits: Int {
        appState.lessonService?.units.count ?? 0
    }

    private var unlockedUnits: Int {
        appState.lessonService?.units.filter(\.isUnlocked).count ?? 0
    }

    private var nextLesson: Lesson? {
        guard let lessonService = appState.lessonService,
              let userId = appState.currentUser?.id else {
            return nil
        }

        for unit in lessonService.units where unit.isUnlocked {
            let lessons = lessonService.getLessons(for: unit)
            for lesson in lessons {
                if let progress = lessonService.getProgress(for: lesson, userId: userId), progress.isFormallyCompleted {
                    continue
                }
                return lesson
            }
        }

        return nil
    }

    private var nextLessonTitle: String {
        guard appState.lessonService != nil,
              appState.currentUser?.id != nil else {
            return "Создайте профиль и начните первый урок"
        }

        if let nextLesson {
            return nextLesson.title
        }

        return totalLessons == 0 ? "Контент скоро появится" : "Курс завершен. Отличная работа!"
    }

    private var weekTotalXP: Int {
        weeklyActivity.reduce(0) { $0 + $1.xp }
    }

    private var weekLessonsCompleted: Int {
        weeklyActivity.reduce(0) { $0 + $1.lessons }
    }

    private var weeklyMaxXP: Int {
        max(weeklyActivity.map(\.xp).max() ?? 0, 1)
    }

    private func normalizedValue(for point: UserService.DailyActivityPoint) -> Double {
        Double(point.xp) / Double(weeklyMaxXP)
    }

    private func refreshWeeklyActivity() {
        guard let userService = appState.userService,
              let userId = appState.currentUser?.id else {
            weeklyActivity = []
            return
        }

        weeklyActivity = userService.fetchLast7DaysActivity(userId: userId)
    }

    private func dayLabel(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "EE"
        return formatter.string(from: date).capitalized
    }

    private func isToday(_ date: Date) -> Bool {
        Calendar.current.isDateInToday(date)
    }
}

#Preview {
    StatsView()
        .environmentObject(AppState())
}

private struct GameCenterLeaderboardSheet: UIViewControllerRepresentable {
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIViewController(context: Context) -> GKGameCenterViewController {
        let controller = GKGameCenterViewController(state: .leaderboards)
        controller.gameCenterDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: GKGameCenterViewController, context: Context) {}

    final class Coordinator: NSObject, GKGameCenterControllerDelegate {
        func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
            gameCenterViewController.dismiss(animated: true)
        }
    }
}
