//
//  OnboardingView.swift
//  gesty
//
//  Экран онбординга для новых пользователей
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState

    @State private var currentPage = 0
    @State private var selectedGoal: Int = 50

    private let pages = [
        OnboardingPage(
            icon: "hand.raised.fingers.spread.fill",
            iconColor: GestyColors.success,
            title: "Добро пожаловать в Gesty!",
            subtitle: "Изучайте русский жестовый язык легко и увлекательно"
        ),
        OnboardingPage(
            icon: "camera.fill",
            iconColor: GestyColors.xp,
            title: "Практикуйтесь с камерой",
            subtitle: "Показывайте жесты, а ИИ проверит правильность в реальном времени"
        ),
        OnboardingPage(
            icon: "flame.fill",
            iconColor: GestyColors.streak,
            title: "Занимайтесь каждый день",
            subtitle: "Поддерживайте серию занятий и соревнуйтесь с друзьями"
        )
    ]

    private let goalOptions = [
        (value: 20, label: "Расслабленно", desc: "5 минут в день"),
        (value: 50, label: "Обычно", desc: "10 минут в день"),
        (value: 100, label: "Серьёзно", desc: "15 минут в день"),
        (value: 150, label: "Интенсивно", desc: "20 минут в день")
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: GestySpacing.xs) {
                ForEach(0..<pages.count + 1, id: \.self) { index in
                    Circle()
                        .fill(index == currentPage ? GestyColors.success : Color.gray.opacity(0.3))
                        .frame(width: 8, height: 8)
                        .animation(.spring(), value: currentPage)
                }
            }
            .padding(.top, GestySpacing.lg)

            TabView(selection: $currentPage) {
                ForEach(0..<pages.count, id: \.self) { index in
                    introPageView(pages[index])
                        .tag(index)
                }

                goalPageView
                    .tag(pages.count)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: currentPage)

            VStack(spacing: GestySpacing.sm) {
                primaryButton
                    .frame(height: 56)

                if currentPage > 0 {
                    GestySkipButton("Назад") {
                        withAnimation {
                            currentPage -= 1
                        }
                    }
                    .transition(.opacity)
                } else {
                    Color.clear
                        .frame(height: 48)
                }
            }
            .padding(.horizontal, GestySpacing.lg)
            .padding(.bottom, GestySpacing.xl)
        }
        .background(GestyColors.background.ignoresSafeArea())
    }

    // MARK: - Page Views

    private func introPageView(_ page: OnboardingPage) -> some View {
        VStack(spacing: GestySpacing.xl) {
            Spacer()

            ZStack {
                Circle()
                    .fill(page.iconColor.opacity(0.15))
                    .frame(width: 140, height: 140)

                Image(systemName: page.icon)
                    .font(.system(size: 60))
                    .foregroundColor(page.iconColor)
            }

            VStack(spacing: GestySpacing.sm) {
                Text(page.title)
                    .font(GestyTypography.title)
                    .foregroundColor(GestyColors.textPrimary)
                    .multilineTextAlignment(.center)

                Text(page.subtitle)
                    .font(GestyTypography.body)
                    .foregroundColor(GestyColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, GestySpacing.lg)
            }

            Spacer()
            Spacer()
        }
        .padding()
    }

    private var goalPageView: some View {
        VStack(spacing: GestySpacing.lg) {
            Spacer()

            VStack(spacing: GestySpacing.sm) {
                Text("Выберите дневную цель")
                    .font(GestyTypography.title)
                    .foregroundColor(GestyColors.textPrimary)

                Text("Вы всегда сможете изменить это позже")
                    .font(GestyTypography.body)
                    .foregroundColor(GestyColors.textSecondary)
            }

            VStack(spacing: GestySpacing.sm) {
                ForEach(goalOptions, id: \.value) { option in
                    GoalOptionRow(
                        label: option.label,
                        description: option.desc,
                        xp: option.value,
                        isSelected: selectedGoal == option.value
                    ) {
                        withAnimation(.spring()) {
                            selectedGoal = option.value
                        }
                    }
                }
            }
            .padding(.horizontal, GestySpacing.lg)

            Spacer()
        }
        .padding()
    }

    @ViewBuilder
    private var primaryButton: some View {
        if currentPage == pages.count {
            GestyPrimaryButton("Начать обучение", icon: "arrow.right") {
                startLearning()
            }
        } else {
            GestyPrimaryButton("Продолжить", icon: "arrow.right") {
                withAnimation {
                    currentPage += 1
                }
            }
        }
    }

    // MARK: - Actions

    private func startLearning() {
        appState.createLocalProfileIfNeeded()
        appState.userService?.setDailyGoal(selectedGoal)
    }
}

private struct OnboardingPage {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
}

private struct GoalOptionRow: View {
    let label: String
    let description: String
    let xp: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: GestySpacing.xxs) {
                    Text(label)
                        .font(GestyTypography.bodyBold)
                        .foregroundColor(GestyColors.textPrimary)

                    Text(description)
                        .font(GestyTypography.caption)
                        .foregroundColor(GestyColors.textSecondary)
                }

                Spacer()

                HStack(spacing: GestySpacing.xxs) {
                    Image(systemName: "bolt.fill")
                        .foregroundColor(GestyColors.xp)
                    Text("\(xp) XP")
                        .font(GestyTypography.bodyBold)
                        .foregroundColor(GestyColors.xp)
                }

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(GestyColors.success)
                        .font(.system(size: 24))
                }
            }
            .padding(GestySpacing.md)
            .background(
                RoundedRectangle(cornerRadius: GestyCornerRadius.medium)
                    .fill(isSelected ? GestyColors.success.opacity(0.1) : GestyColors.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: GestyCornerRadius.medium)
                    .stroke(isSelected ? GestyColors.success : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppState())
}
