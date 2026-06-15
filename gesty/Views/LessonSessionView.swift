//
//  LessonSessionView.swift
//  gesty
//
//  Экран прохождения урока
//

import SwiftUI
import SwiftData
import Lottie
import AVFoundation

struct LessonSessionView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel: LessonSessionViewModel

    let lesson: Lesson

    private var finalLessonXP: Int {
        viewModel.earnedXP
    }

    init(lesson: Lesson, lessonService: LessonService) {
        self.lesson = lesson
        _viewModel = StateObject(wrappedValue: LessonSessionViewModel(lesson: lesson, lessonService: lessonService))
    }
    
    var body: some View {
        ZStack {
            // Основной контент
            VStack(spacing: 0) {
                // Хедер с прогрессом
                headerView
                
                // Контент задания
                if viewModel.isCompleted {
                    LessonCompletedView(
                        earnedXP: finalLessonXP,
                        correctAnswers: viewModel.correctAnswers,
                        totalTasks: viewModel.totalTasks
                    ) {
                        finishLesson()
                    }
                } else if let task = viewModel.currentTask {
                    taskView(for: task)
                }
            }
        }
        .background(GestyColors.background.ignoresSafeArea())
        .onDisappear {
            viewModel.cleanup()
        }
    }
    
    // MARK: - Header
    
    private var headerView: some View {
        VStack(spacing: GestySpacing.sm) {
            HStack {
                // Кнопка закрытия
                GestyIconButton(icon: "xmark", size: 40) {
                    dismiss()
                }
                
                // Прогресс бар
                GestyLessonProgressBar(
                    progress: viewModel.progressValue,
                    total: viewModel.totalTasks,
                    current: viewModel.currentTaskIndex + 1
                )
                
                // Жизни
                GestyHeartsView(hearts: viewModel.hearts)
            }
            .padding(.horizontal, GestySpacing.md)
        }
        .padding(.top, GestySpacing.sm)
        .padding(.bottom, GestySpacing.md)
        .background(GestyColors.background)
    }
    
    // MARK: - Task Views
    
    @ViewBuilder
    private func taskView(for task: LessonTask) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: GestySpacing.lg) {
                    switch task.taskType {
                    case .theory:
                        theoryTaskView(task)
                    case .gestureCamera:
                        gestureCameraTaskView(task)
                    case .gestureToMeaning:
                        gestureToMeaningTaskView(task)
                    case .meaningToGesture:
                        meaningToGestureTaskView(task)
                    case .matchPairs:
                        matchPairsTaskView(task)
                    case .fillBlank:
                        fillBlankTaskView(task)
                    }
                }
                .padding(.horizontal, GestySpacing.md)
                .padding(.top, GestySpacing.md)
            }
            
            if viewModel.isAnswerRevealed {
                GestyResultBanner(
                    isCorrect: viewModel.isCorrect ?? false,
                    message: viewModel.isCorrect == true ? "+\(task.xpReward) XP" : "",
                    correctAnswer: viewModel.isCorrect == false ? task.correctAnswer : nil
                )
                .padding(.horizontal, GestySpacing.md)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            
            bottomButtonSection
        }
    }
    
    // MARK: - Theory Task
    
    private func theoryTaskView(_ task: LessonTask) -> some View {
        VStack(alignment: .leading, spacing: GestySpacing.lg) {
            Text(task.promptText)
                .font(GestyTypography.title2)
                .foregroundColor(GestyColors.textPrimary)
            
            if let content = task.theoryContent {
                TheoryContentView(content: content)
            }
        }
    }
    
    // MARK: - Gesture Camera Task
    
    private func gestureCameraTaskView(_ task: LessonTask) -> some View {
        let taskGestureType: GestureType = {
            if let gestureId = task.gestureId {
                return viewModel.lessonServicePublic.gestureType(for: gestureId)
            }
            return .static
        }()

        return VStack(spacing: GestySpacing.lg) {
            Text(task.promptText)
                .font(GestyTypography.title2)
                .foregroundColor(GestyColors.textPrimary)

            Text(task.correctAnswer)
                .font(GestyTypography.gesture)
                .foregroundColor(GestyColors.success)
                .padding(.vertical, GestySpacing.md)

            if viewModel.gestureConfirmed {
                VStack(spacing: GestySpacing.md) {
                    ZStack {
                        Circle()
                            .fill(GestyColors.success.opacity(0.15))
                            .frame(width: 120, height: 120)

                        Image(systemName: "checkmark")
                            .font(.system(size: 48, weight: .bold))
                            .foregroundColor(GestyColors.success)
                    }

                    Text("Отлично!")
                        .font(GestyTypography.title2)
                        .foregroundColor(GestyColors.success)
                }
                .padding(.vertical, GestySpacing.xl)
            } else {
                GestureCameraView(
                    predictedGesture: $viewModel.predictedGesture,
                    holdProgress: viewModel.gestureHoldProgress,
                    expectedGesture: task.correctAnswer,
                    gestureType: taskGestureType,
                    onGestureDetected: { gesture, _ in
                        viewModel.updatePredictedGesture(gesture, gestureType: taskGestureType)
                    }
                )
                .frame(height: 300)
                .clipShape(RoundedRectangle(cornerRadius: GestyCornerRadius.xl))
                .id(task.id)
            }
        }
    }

    // MARK: - Gesture to Meaning Task
    
    private func gestureToMeaningTaskView(_ task: LessonTask) -> some View {
        VStack(spacing: GestySpacing.lg) {
            Text(task.promptText)
                .font(GestyTypography.title2)
                .foregroundColor(GestyColors.textPrimary)
            
            // Изображение жеста
            if let gestureId = task.gestureId {
                let imageName = gestureId.lowercased()
                Image(imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: GestyCornerRadius.medium))
            }
            
            // Варианты ответов
            VStack(spacing: GestySpacing.sm) {
                ForEach(task.options, id: \.self) { option in
                    let isSelected = viewModel.selectedAnswer == option
                    let isCorrect: Bool? = viewModel.isAnswerRevealed
                        ? (option == task.correctAnswer)
                        : nil
                    
                    GestyOptionButton(
                        option,
                        isSelected: isSelected,
                        isCorrect: isSelected ? isCorrect : (viewModel.isAnswerRevealed && option == task.correctAnswer ? true : nil)
                    ) {
                        viewModel.selectAnswer(option)
                    }
                    .disabled(viewModel.isAnswerRevealed)
                }
            }
        }
    }
    
    // MARK: - Meaning to Gesture Task
    
    private func meaningToGestureTaskView(_ task: LessonTask) -> some View {
        VStack(spacing: GestySpacing.lg) {
            Text(task.promptText)
                .font(GestyTypography.title2)
                .foregroundColor(GestyColors.textPrimary)
            
            // Варианты с жестами (картинки/плейсхолдеры)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: GestySpacing.md) {
                ForEach(task.options, id: \.self) { option in
                    let isSelected = viewModel.selectedAnswer == option
                    let isCorrect: Bool? = viewModel.isAnswerRevealed
                        ? (option == task.correctAnswer)
                        : nil
                    
                    GestureOptionCard(
                        gestureLabel: option,
                        isSelected: isSelected,
                        isCorrect: isCorrect
                    ) {
                        viewModel.selectAnswer(option)
                    }
                    .disabled(viewModel.isAnswerRevealed)
                }
            }
        }
    }
    
    // MARK: - Match Pairs Task (Упрощённая версия)
    
    private func matchPairsTaskView(_ task: LessonTask) -> some View {
        VStack(spacing: GestySpacing.lg) {
            Text(task.promptText)
                .font(GestyTypography.title2)
                .foregroundColor(GestyColors.textPrimary)
            
            Text("Сопоставление пар будет доступно в следующем обновлении")
                .font(GestyTypography.body)
                .foregroundColor(GestyColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding()
        }
    }
    
    // MARK: - Fill Blank Task
    
    private func fillBlankTaskView(_ task: LessonTask) -> some View {
        VStack(spacing: GestySpacing.lg) {
            Text(task.promptText)
                .font(GestyTypography.title2)
                .foregroundColor(GestyColors.textPrimary)
            
            // Варианты
            VStack(spacing: GestySpacing.sm) {
                ForEach(task.options, id: \.self) { option in
                    let isSelected = viewModel.selectedAnswer == option
                    
                    GestyOptionButton(
                        option,
                        isSelected: isSelected
                    ) {
                        viewModel.selectAnswer(option)
                    }
                    .disabled(viewModel.isAnswerRevealed)
                }
            }
        }
    }
    
    // MARK: - Bottom Button
    
    private var bottomButtonSection: some View {
        VStack(spacing: GestySpacing.sm) {
            if viewModel.isAnswerRevealed {
                GestyPrimaryButton("Продолжить", icon: "arrow.right") {
                    withAnimation(.spring()) {
                        viewModel.nextTask()
                    }
                }
            } else if viewModel.currentTask?.taskType == .theory {
                GestyPrimaryButton("Понятно", icon: "checkmark") {
                    viewModel.checkAnswer()
                }
            } else if viewModel.currentTask?.taskType == .gestureCamera {
                if !viewModel.gestureConfirmed {
                    GestySkipButton("Не могу показать сейчас") {
                        viewModel.checkAnswer()
                    }
                }
            } else {
                GestyPrimaryButton("Проверить", isEnabled: viewModel.canContinue) {
                    withAnimation(.spring()) {
                        viewModel.checkAnswer()
                    }
                }
            }
        }
        .padding(.horizontal, GestySpacing.md)
        .padding(.vertical, GestySpacing.md)
        .background(GestyColors.background)
    }
    
    // MARK: - Actions
    
    private func finishLesson() {
        appState.completeLesson(
            lesson.id,
            correctAnswers: viewModel.correctAnswers,
            totalTasks: viewModel.totalTasks,
            earnedXP: finalLessonXP
        )
        dismiss()
    }
}

// MARK: - Supporting Views

struct TheoryContentView: View {
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: GestySpacing.md) {
            ForEach(Array(content.components(separatedBy: "\n\n").enumerated()), id: \.offset) { index, paragraph in
                if paragraph.hasPrefix("# ") {
                    Text(paragraph.replacingOccurrences(of: "# ", with: ""))
                        .font(GestyTypography.title2)
                        .foregroundColor(GestyColors.textPrimary)
                } else if paragraph.hasPrefix("**") {
                    Text(paragraph.replacingOccurrences(of: "**", with: ""))
                        .font(GestyTypography.bodyBold)
                        .foregroundColor(GestyColors.textPrimary)
                } else if paragraph.hasPrefix("![") && paragraph.hasSuffix("]") {
                    let imageName = String(paragraph.dropFirst(2).dropLast())
                    Image(imageName)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: GestyCornerRadius.medium))
                        .padding(.vertical, GestySpacing.sm)
                } else {
                    Text(paragraph)
                        .font(GestyTypography.body)
                        .foregroundColor(GestyColors.textSecondary)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: GestyCornerRadius.large)
                .fill(GestyColors.cardBackground)
        )
    }
}

// Удален GesturePlaceholder, так как теперь используется LottieView

struct GestureOptionCard: View {
    let gestureLabel: String
    let isSelected: Bool
    let isCorrect: Bool?
    let action: () -> Void
    
    private var borderColor: Color {
        if let isCorrect = isCorrect {
            return isCorrect ? GestyColors.success : GestyColors.error
        }
        return isSelected ? GestyColors.xp : Color.gray.opacity(0.2)
    }
    
    private var backgroundColor: Color {
        if let isCorrect = isCorrect {
            return isCorrect ? GestyColors.success.opacity(0.1) : GestyColors.error.opacity(0.1)
        }
        return isSelected ? GestyColors.xp.opacity(0.1) : GestyColors.cardBackground
    }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: GestySpacing.sm) {
                Image(gestureLabel.lowercased())
                    .resizable()
                    .scaledToFit()
                    .frame(height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: GestyCornerRadius.medium))
            }
            .padding(GestySpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: GestyCornerRadius.large)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: GestyCornerRadius.large)
                    .stroke(borderColor, lineWidth: isSelected || isCorrect != nil ? 3 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Lesson Completed View

struct LessonCompletedView: View {
    let earnedXP: Int
    let correctAnswers: Int
    let totalTasks: Int
    let onContinue: () -> Void

    @State private var showAnimation = false

    private var accuracy: Int {
        guard totalTasks > 0 else { return 0 }
        return Int((Double(correctAnswers) / Double(totalTasks)) * 100)
    }

    var body: some View {
        VStack(spacing: GestySpacing.xl) {
            Spacer()

            ZStack {
                Circle()
                    .fill(GestyColors.success.opacity(0.15))
                    .frame(width: 180, height: 180)
                    .scaleEffect(showAnimation ? 1.0 : 0.5)

                Image(systemName: "checkmark")
                    .font(.system(size: 72, weight: .bold))
                    .foregroundColor(GestyColors.success)
                    .scaleEffect(showAnimation ? 1.0 : 0.0)
            }
            .animation(.spring(response: 0.6, dampingFraction: 0.6), value: showAnimation)
            
            VStack(spacing: GestySpacing.sm) {
                Text("Урок завершён!")
                    .font(GestyTypography.largeTitle)
                    .foregroundColor(GestyColors.textPrimary)
                
                Text("Отличная работа!")
                    .font(GestyTypography.body)
                    .foregroundColor(GestyColors.textSecondary)
            }
            .opacity(showAnimation ? 1 : 0)
            .offset(y: showAnimation ? 0 : 20)
            .animation(.easeOut(duration: 0.5).delay(0.2), value: showAnimation)
            
            // Статистика
            HStack(spacing: GestySpacing.lg) {
                StatItem(
                    icon: "bolt.fill",
                    value: "+\(earnedXP)",
                    label: "XP",
                    color: GestyColors.xp
                )
                
                StatItem(
                    icon: "checkmark.circle.fill",
                    value: "\(accuracy)%",
                    label: "Точность",
                    color: GestyColors.success
                )
            }
            .opacity(showAnimation ? 1 : 0)
            .animation(.easeOut(duration: 0.5).delay(0.4), value: showAnimation)
            
            Spacer()
            
            GestyPrimaryButton("Продолжить", icon: "arrow.right") {
                onContinue()
            }
            .padding(.horizontal, GestySpacing.md)
            .padding(.bottom, GestySpacing.xl)
        }
        .onAppear {
            withAnimation {
                showAnimation = true
            }
        }
    }
}

private struct StatItem: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: GestySpacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundColor(color)
            
            Text(value)
                .font(GestyTypography.title)
                .foregroundColor(GestyColors.textPrimary)
            
            Text(label)
                .font(GestyTypography.caption)
                .foregroundColor(GestyColors.textSecondary)
        }
        .frame(width: 100)
        .padding(.vertical, GestySpacing.md)
        .background(
            RoundedRectangle(cornerRadius: GestyCornerRadius.large)
                .fill(GestyColors.cardBackground)
        )
    }
}

#Preview {
    let lesson = Lesson(title: "Test", subtitle: "Test", orderIndex: 0)
    let config = ModelConfiguration(isStoredInMemoryOnly: true, allowsSave: false)
    let container = try! ModelContainer(for: Unit.self, Lesson.self, LessonTask.self, LessonProgress.self, Gesture.self, configurations: config)
    let service = LessonService(modelContext: container.mainContext)
    LessonSessionView(lesson: lesson, lessonService: service)
        .environmentObject(AppState())
}
