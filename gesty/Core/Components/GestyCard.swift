import SwiftUI

// MARK: - Base Card

struct GestyCard<Content: View>: View {
    let content: Content
    let padding: CGFloat
    
    init(padding: CGFloat = GestySpacing.lg, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    
    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: GestyCornerRadius.card, style: .continuous)
                    .fill(GestyColors.cardBackground)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

// MARK: - Stat Card (XP, Streak, ...)

struct GestyStatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    let gradient: LinearGradient?
    
    init(
        icon: String,
        value: String,
        label: String,
        color: Color,
        gradient: LinearGradient? = nil
    ) {
        self.icon = icon
        self.value = value
        self.label = label
        self.color = color
        self.gradient = gradient
    }
    
    var body: some View {
        VStack(spacing: GestySpacing.xs) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 48, height: 48)
                
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(color)
            }
            
            Text(value)
                .font(GestyTypography.title2)
                .foregroundColor(GestyColors.textPrimary)
            
            Text(label)
                .font(GestyTypography.caption)
                .foregroundColor(GestyColors.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, GestySpacing.md)
        .background(
            RoundedRectangle(cornerRadius: GestyCornerRadius.card, style: .continuous)
                .fill(GestyColors.cardBackground)
        )
    }
}

// MARK: - Streak Card

struct GestyStreakCard: View {
    let streak: Int
    let isActive: Bool
    
    var body: some View {
        HStack(spacing: GestySpacing.md) {
            ZStack {
                Circle()
                    .fill(
                        isActive
                            ? GestyColors.streak.opacity(0.2)
                            : Color.gray.opacity(0.15)
                    )
                    .frame(width: 64, height: 64)
                
                Image(systemName: isActive ? "flame.fill" : "flame")
                    .font(.system(size: 32))
                    .foregroundColor(isActive ? GestyColors.streak : .gray)
            }
            
            VStack(alignment: .leading, spacing: GestySpacing.xxs) {
                Text("\(streak)")
                    .font(GestyTypography.title)
                    .foregroundColor(isActive ? GestyColors.streak : .gray)
                +
                Text(" дней подряд")
                    .font(GestyTypography.body)
                    .foregroundColor(GestyColors.textSecondary)
                
                Text(isActive ? "Отличная серия! Продолжай!" : "Начни заниматься сегодня")
                    .font(GestyTypography.caption)
                    .foregroundColor(GestyColors.textTertiary)
            }
            
            Spacer()
        }
        .padding(GestySpacing.md)
        .background(
            RoundedRectangle(cornerRadius: GestyCornerRadius.card, style: .continuous)
                .fill(GestyColors.cardBackground)
        )
    }
}

// MARK: - XP Progress Card

struct GestyXPCard: View {
    let currentXP: Int
    let dailyGoal: Int
    
    private var progress: Double {
        min(Double(currentXP) / Double(dailyGoal), 1.0)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: GestySpacing.sm) {
            HStack {
                Image(systemName: "bolt.fill")
                    .foregroundColor(GestyColors.xp)
                Text("Дневная цель")
                    .font(GestyTypography.bodyBold)
                    .foregroundColor(GestyColors.textPrimary)
                Spacer()
                Text("\(currentXP)/\(dailyGoal) XP")
                    .font(GestyTypography.caption)
                    .foregroundColor(GestyColors.textSecondary)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.gray.opacity(0.15))
                        .frame(height: 12)
                    
                    RoundedRectangle(cornerRadius: 6)
                        .fill(GestyColors.xpGradient)
                        .frame(width: geometry.size.width * progress, height: 12)
                }
            }
            .frame(height: 12)
            
            if currentXP >= dailyGoal {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(GestyColors.success)
                    Text("Цель достигнута!")
                        .font(GestyTypography.caption)
                        .foregroundColor(GestyColors.success)
                }
            }
        }
        .padding(GestySpacing.md)
        .background(
            RoundedRectangle(cornerRadius: GestyCornerRadius.card, style: .continuous)
                .fill(GestyColors.cardBackground)
        )
    }
}

// MARK: - Lesson Card

struct GestyLessonCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let progress: Double
    let isLocked: Bool
    let isCurrent: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: GestySpacing.md) {
                // Иконка урока
                ZStack {
                    Circle()
                        .fill(
                            isLocked
                                ? Color.gray.opacity(0.2)
                                : (isCurrent ? GestyColors.success : GestyColors.xp.opacity(0.2))
                        )
                        .frame(width: 56, height: 56)
                    
                    if isLocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.gray)
                    } else if progress >= 1.0 {
                        Image(systemName: "checkmark")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.white)
                    } else {
                        Image(systemName: icon)
                            .font(.system(size: 24))
                            .foregroundColor(isCurrent ? .white : GestyColors.xp)
                    }
                }
                
                VStack(alignment: .leading, spacing: GestySpacing.xxs) {
                    Text(title)
                        .font(GestyTypography.bodyBold)
                        .foregroundColor(isLocked ? .gray : GestyColors.textPrimary)
                    
                    Text(subtitle)
                        .font(GestyTypography.caption)
                        .foregroundColor(GestyColors.textSecondary)
                    
                    if !isLocked && progress > 0 && progress < 1.0 {
                        ProgressView(value: progress)
                            .tint(GestyColors.success)
                            .frame(width: 120)
                    }
                }
                
                Spacer()
                
                if !isLocked {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(GestyColors.textTertiary)
                }
            }
            .padding(GestySpacing.md)
            .background(
                RoundedRectangle(cornerRadius: GestyCornerRadius.card, style: .continuous)
                    .fill(GestyColors.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: GestyCornerRadius.card, style: .continuous)
                    .stroke(isCurrent ? GestyColors.success : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isLocked)
        .opacity(isLocked ? 0.7 : 1.0)
    }
}

// MARK: - Previews

#Preview("Cards") {
    ScrollView {
        VStack(spacing: 16) {
            GestyCard {
                Text("Базовая карточка")
                    .font(GestyTypography.body)
            }
            
            HStack(spacing: 12) {
                GestyStatCard(
                    icon: "bolt.fill",
                    value: "1,250",
                    label: "Всего XP",
                    color: GestyColors.xp
                )
                GestyStatCard(
                    icon: "flame.fill",
                    value: "7",
                    label: "Streak",
                    color: GestyColors.streak
                )
                GestyStatCard(
                    icon: "trophy.fill",
                    value: "#12",
                    label: "Рейтинг",
                    color: GestyColors.league
                )
            }
            
            GestyStreakCard(streak: 7, isActive: true)
            GestyStreakCard(streak: 0, isActive: false)
            
            GestyXPCard(currentXP: 35, dailyGoal: 50)
            GestyXPCard(currentXP: 50, dailyGoal: 50)
            
            GestyLessonCard(
                title: "Алфавит А-Е",
                subtitle: "6 букв • 5 мин",
                icon: "hand.raised.fill",
                progress: 0.6,
                isLocked: false,
                isCurrent: true
            ) {}
            
            GestyLessonCard(
                title: "Алфавит Ж-К",
                subtitle: "5 букв • 5 мин",
                icon: "hand.raised.fill",
                progress: 0,
                isLocked: true,
                isCurrent: false
            ) {}
        }
        .padding()
    }
}
