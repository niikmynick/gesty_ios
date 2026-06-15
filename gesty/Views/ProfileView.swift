import SwiftUI
import UIKit

struct ProfileView: View {
    @EnvironmentObject var appState: AppState

    @State private var showSettings = false
    @State private var showEditName = false
    @State private var showDeleteAllProgressAlert = false
    @State private var showSignOutAlert = false
    @State private var newName = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: GestySpacing.lg) {
                    settingsSection
                    dangerZoneSection
                }
                .padding(.horizontal, GestySpacing.md)
                .padding(.vertical, GestySpacing.lg)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        newName = appState.currentUser?.name ?? ""
                        showEditName = true
                    } label: {
                        avatarView(size: 32)
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet()
                    .environmentObject(appState)
            }
            .alert("Изменить имя", isPresented: $showEditName) {
                TextField("Новое имя", text: $newName)
                Button("Отмена", role: .cancel) {}
                Button("Сохранить") {
                    let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    appState.userService?.updateUserName(trimmed)
                }
            }
            .alert("Удалить весь прогресс?", isPresented: $showDeleteAllProgressAlert) {
                Button("Отмена", role: .cancel) {}
                Button("Удалить", role: .destructive) {
                    appState.wipeAllProgressAndReturnToOnboarding()
                }
            } message: {
                Text("Будет удален весь локальный прогресс и профиль. Приложение вернется на онбординг, а прогресс Game Center будет очищен (насколько это позволяет платформа).")
            }
            .alert("Выйти из профиля?", isPresented: $showSignOutAlert) {
                Button("Отмена", role: .cancel) {}
                Button("Выйти", role: .destructive) {
                    appState.signOutProfile()
                }
            } message: {
                Text("Вы выйдете из локального профиля на этом устройстве. Данные в Game Center останутся и восстановятся после повторного входа.")
            }
        }
    }

    // MARK: - Settings Section

    private func avatarView(size: CGFloat) -> some View {
        Group {
            if let data = appState.currentUser?.avatarImageData,
               let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else {
                ZStack {
                    Circle()
                        .fill(GestyColors.success.opacity(0.15))
                        .frame(width: size, height: size)

                    Image(systemName: "person.fill")
                        .font(.system(size: size * 0.44, weight: .semibold))
                        .foregroundColor(GestyColors.success)
                }
            }
        }
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: GestySpacing.sm) {
            SettingsRow(icon: "bell.fill", title: "Уведомления", color: GestyColors.error) {
                showSettings = true
            }

            SettingsRow(icon: "target", title: "Дневная цель", color: GestyColors.xp) {
                showSettings = true
            }

            SettingsRow(icon: "person.fill", title: "Имя", color: GestyColors.success) {
                newName = appState.currentUser?.name ?? ""
                showEditName = true
            }

            SettingsRow(
                icon: "rectangle.portrait.and.arrow.right",
                title: "Выйти из профиля",
                color: GestyColors.textSecondary,
                showsChevron: false
            ) {
                showSignOutAlert = true
            }

            NavigationLink {
                HelpView()
            } label: {
                SettingsRow(icon: "questionmark.circle.fill", title: "Помощь", color: GestyColors.textSecondary) {}
                    .allowsHitTesting(false)
            }
            .buttonStyle(.plain)
        }
    }

    private var dangerZoneSection: some View {
        VStack(alignment: .leading, spacing: GestySpacing.sm) {
            Text("Удаление данных")
                .font(GestyTypography.title3)
                .foregroundColor(GestyColors.error)
                .padding(.horizontal, GestySpacing.xs)

            SettingsRow(
                icon: "trash.fill",
                title: "Удалить профиль и весь прогресс",
                color: GestyColors.error,
                titleColor: GestyColors.error,
                showsChevron: false
            ) {
                showDeleteAllProgressAlert = true
            }
        }
    }
}

struct SettingsRow: View {
    let icon: String
    let title: String
    let color: Color
    let titleColor: Color
    let showsChevron: Bool
    let action: () -> Void

    init(
        icon: String,
        title: String,
        color: Color,
        titleColor: Color = GestyColors.textPrimary,
        showsChevron: Bool = true,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.title = title
        self.color = color
        self.titleColor = titleColor
        self.showsChevron = showsChevron
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: GestySpacing.md) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(color)
                    .frame(width: 28)

                Text(title)
                    .font(GestyTypography.body)
                    .foregroundColor(titleColor)

                Spacer()

                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14))
                        .foregroundColor(GestyColors.textTertiary)
                }
            }
            .padding(GestySpacing.md)
            .background(
                RoundedRectangle(cornerRadius: GestyCornerRadius.medium)
                    .fill(GestyColors.cardBackground)
            )
        }
        .buttonStyle(.plain)
    }
}

struct SettingsSheet: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var notificationsEnabled: Bool = true
    @State private var selectedGoal: Int = 50

    private let goalOptions = [20, 50, 100, 150]

    var body: some View {
        NavigationStack {
            List {
                Section("Уведомления") {
                    Toggle("Напоминания о занятиях", isOn: $notificationsEnabled)
                        .tint(GestyColors.success)
                        .onChange(of: notificationsEnabled) { _, newValue in
                            appState.userService?.setNotificationsEnabled(newValue)
                        }
                }

                Section("Дневная цель XP") {
                    ForEach(goalOptions, id: \.self) { goal in
                        HStack {
                            Text("\(goal) XP")
                            Spacer()
                            if goal == selectedGoal {
                                Image(systemName: "checkmark")
                                    .foregroundColor(GestyColors.success)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedGoal = goal
                            appState.userService?.setDailyGoal(goal)
                        }
                    }
                }
            }
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            notificationsEnabled = appState.currentUser?.notificationsEnabled ?? true
            selectedGoal = appState.currentUser?.dailyGoalXP ?? 50
        }
    }
}

struct HelpView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: GestySpacing.md) {
                GestyCard {
                    VStack(alignment: .leading, spacing: GestySpacing.xs) {
                        Text("Что происходит")
                            .font(GestyTypography.bodyBold)
                            .foregroundColor(GestyColors.textPrimary)

                        Text("Gesty обучает русскому жестовому языку по шагам: теория, практика, задания и проверка жестов через камеру с локальной ИИ-моделью.")
                            .font(GestyTypography.body)
                            .foregroundColor(GestyColors.textSecondary)
                    }
                }

                GestyCard {
                    VStack(alignment: .leading, spacing: GestySpacing.xs) {
                        Text("Зачем это нужно")
                            .font(GestyTypography.bodyBold)
                            .foregroundColor(GestyColors.textPrimary)

                        Text("Регулярные короткие занятия помогают закреплять жесты быстрее. Прогресс и активность сохраняются локально, поэтому можно учиться даже без интернета.")
                            .font(GestyTypography.body)
                            .foregroundColor(GestyColors.textSecondary)
                    }
                }

                GestyCard {
                    VStack(alignment: .leading, spacing: GestySpacing.xs) {
                        Text("Что делать, если что-то не работает")
                            .font(GestyTypography.bodyBold)
                            .foregroundColor(GestyColors.textPrimary)

                        Text("1. Проверьте доступ к камере в настройках iOS.\n2. Перезапустите приложение.\n3. Если проблема осталась - напишите нам.")
                            .font(GestyTypography.body)
                            .foregroundColor(GestyColors.textSecondary)
                    }
                }

                GestyCard {
                    VStack(alignment: .leading, spacing: GestySpacing.sm) {
                        Text("Связаться с нами")
                            .font(GestyTypography.bodyBold)
                            .foregroundColor(GestyColors.textPrimary)

                        Link(destination: URL(string: "mailto:your-email@example.com")!) {
                            contactButton(title: "Почта", subtitle: "your-email@example.com", icon: "envelope.fill")
                        }

                        Link(destination: URL(string: "https://t.me/your_telegram_handle")!) {
                            contactButton(title: "Telegram", subtitle: "@your_telegram_handle", icon: "paperplane.fill")
                        }
                    }
                }
            }
            .padding(.horizontal, GestySpacing.md)
            .padding(.vertical, GestySpacing.lg)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Помощь")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func contactButton(title: String, subtitle: String, icon: String) -> some View {
        HStack(spacing: GestySpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(GestyColors.xp)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(GestyTypography.bodyBold)
                    .foregroundColor(GestyColors.textPrimary)

                Text(subtitle)
                    .font(GestyTypography.caption)
                    .foregroundColor(GestyColors.textSecondary)
            }

            Spacer()

            Image(systemName: "arrow.up.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(GestyColors.textTertiary)
        }
        .padding(GestySpacing.md)
        .background(
            RoundedRectangle(cornerRadius: GestyCornerRadius.medium)
                .fill(GestyColors.secondaryBackground)
        )
    }
}

#Preview {
    ProfileView()
        .environmentObject(AppState())
}
