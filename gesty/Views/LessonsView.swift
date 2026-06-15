import SwiftUI

struct LessonsView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedLesson: Lesson?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: GestySpacing.lg) {
                    if let units = appState.lessonService?.units {
                        ForEach(units, id: \.id) { unit in
                            UnitSection(
                                unit: unit,
                                userId: appState.currentUser?.id,
                                lessonService: appState.lessonService,
                                onSelectLesson: { lesson in
                                    selectedLesson = lesson
                                }
                            )
                        }
                    } else {
                        VStack(spacing: GestySpacing.md) {
                            ProgressView()
                            Text("Загрузка уроков...")
                                .font(GestyTypography.body)
                                .foregroundColor(GestyColors.textSecondary)
                        }
                        .padding(.top, GestySpacing.xxl)
                    }
                }
                .padding(.horizontal, GestySpacing.md)
                .padding(.vertical, GestySpacing.lg)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Обучение")
            .navigationBarTitleDisplayMode(.large)
            .fullScreenCover(item: $selectedLesson) { lesson in
                LessonSessionView(lesson: lesson, lessonService: appState.lessonService!)
                    .environmentObject(appState)
            }
        }
    }
}

struct UnitSection: View {
    let unit: Unit
    let userId: UUID?
    let lessonService: LessonService?
    let onSelectLesson: (Lesson) -> Void

    private var lessons: [Lesson] {
        lessonService?.getLessons(for: unit) ?? []
    }

    var body: some View {
        VStack(alignment: .leading, spacing: GestySpacing.md) {
            HStack(alignment: .center, spacing: GestySpacing.sm) {
                ZStack {
                    Circle()
                        .fill(unit.isUnlocked ? GestyColors.success.opacity(0.15) : Color.gray.opacity(0.15))
                        .frame(width: 48, height: 48)

                    Image(systemName: unit.icon)
                        .font(.system(size: 22))
                        .foregroundColor(unit.isUnlocked ? GestyColors.success : .gray)
                }

                VStack(alignment: .leading, spacing: GestySpacing.xxs) {
                    Text(unit.title)
                        .font(GestyTypography.title3)
                        .foregroundColor(unit.isUnlocked ? GestyColors.textPrimary : .gray)
                        .lineLimit(1)

                    Text(unit.subtitle)
                        .font(GestyTypography.caption)
                        .foregroundColor(GestyColors.textSecondary)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if !unit.isUnlocked {
                    Image(systemName: "lock.fill")
                        .foregroundColor(.gray)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: GestySpacing.sm) {
                ForEach(lessons, id: \.id) { lesson in
                    let lessonProgress = getLessonProgress(for: lesson)
                    LessonRow(
                        lesson: lesson,
                        isLocked: !unit.isUnlocked,
                        progress: getProgress(for: lesson),
                        lessonProgress: lessonProgress,
                        isCurrent: isCurrentLesson(lesson)
                    ) {
                        if unit.isUnlocked {
                            onSelectLesson(lesson)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(GestySpacing.md)
        .background(
            RoundedRectangle(cornerRadius: GestyCornerRadius.xl, style: .continuous)
                .fill(GestyColors.cardBackground)
        )
        .opacity(unit.isUnlocked ? 1.0 : 0.7)
    }

    private func getProgress(for lesson: Lesson) -> Double {
        guard let userId = userId,
              let progress = lessonService?.getProgress(for: lesson, userId: userId) else {
            return 0
        }

        if progress.isFormallyCompleted {
            return 1.0
        }

        return progress.accuracy
    }

    private func getLessonProgress(for lesson: Lesson) -> LessonProgress? {
        guard let userId else { return nil }
        return lessonService?.getProgress(for: lesson, userId: userId)
    }

    private func isCurrentLesson(_ lesson: Lesson) -> Bool {
        guard unit.isUnlocked else { return false }

        for current in lessons {
            let progress = getLessonProgress(for: current)
            if progress?.isFormallyCompleted != true {
                return current.id == lesson.id
            }
        }
        return false
    }
}

struct LessonRow: View {
    let lesson: Lesson
    let isLocked: Bool
    let progress: Double
    let lessonProgress: LessonProgress?
    let isCurrent: Bool
    let action: () -> Void

    private var isFormallyCompleted: Bool {
        lessonProgress?.isFormallyCompleted == true
    }

    private var modeTitle: String {
        switch lesson.lessonMode {
        case .noCamera:
            return "Без камеры"
        case .cameraFocused:
            return "Фокус: камера"
        case .mixed:
            return "Смешанный"
        }
    }

    private var modeIcon: String {
        switch lesson.lessonMode {
        case .noCamera:
            return "square.grid.2x2"
        case .cameraFocused:
            return "camera.fill"
        case .mixed:
            return "slider.horizontal.3"
        }
    }

    private var statusIcon: String {
        if isLocked { return "lock.fill" }
        if isFormallyCompleted { return "checkmark" }
        return "play.fill"
    }

    private var statusColor: Color {
        if isLocked { return .gray }
        if isFormallyCompleted { return GestyColors.success }
        if isCurrent { return GestyColors.xp }
        return GestyColors.textSecondary
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: GestySpacing.md) {
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.15))
                        .frame(width: 44, height: 44)

                    if progress > 0 && progress < 1.0 && !isLocked {
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(statusColor, lineWidth: 3)
                            .frame(width: 44, height: 44)
                            .rotationEffect(.degrees(-90))
                    }

                    Image(systemName: statusIcon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(statusColor)
                }

                VStack(alignment: .leading, spacing: GestySpacing.xxs) {
                    Text(lesson.title)
                        .font(GestyTypography.bodyBold)
                        .foregroundColor(isLocked ? .gray : GestyColors.textPrimary)
                        .lineLimit(1)

                    if isFormallyCompleted,
                       let lessonProgress {
                        HStack(spacing: GestySpacing.xs) {
                            Text("Формально пройден")
                                .font(GestyTypography.caption)
                                .foregroundColor(GestyColors.success)

                            Text("•")
                                .foregroundColor(GestyColors.textTertiary)

                            Text("Правильных: \(lessonProgress.correctAnswers)/\(lessonProgress.totalTasks)")
                                .font(GestyTypography.caption)
                                .foregroundColor(GestyColors.textSecondary)

                            Text("•")
                                .foregroundColor(GestyColors.textTertiary)

                            Label(modeTitle, systemImage: modeIcon)
                                .font(GestyTypography.caption)
                                .foregroundColor(GestyColors.textSecondary)
                        }
                    } else {
                        HStack(spacing: GestySpacing.xs) {
                            Text(lesson.subtitle)
                                .font(GestyTypography.caption)
                                .foregroundColor(GestyColors.textSecondary)
                                .lineLimit(1)

                            Text("•")
                                .foregroundColor(GestyColors.textTertiary)

                            HStack(spacing: 2) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 10))
                                Text("\(lesson.xpReward) XP")
                            }
                            .font(GestyTypography.caption)
                            .foregroundColor(GestyColors.xp)

                            Text("•")
                                .foregroundColor(GestyColors.textTertiary)

                            Label(modeTitle, systemImage: modeIcon)
                                .font(GestyTypography.caption)
                                .foregroundColor(GestyColors.textSecondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if !isLocked {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(GestyColors.textTertiary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, GestySpacing.xs)
        }
        .buttonStyle(.plain)
        .disabled(isLocked)
    }
}

#Preview {
    LessonsView()
        .environmentObject(AppState())
}
