import SwiftUI

// MARK: - Primary Button

struct GestyPrimaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    let isEnabled: Bool
    let isLoading: Bool
    
    init(
        _ title: String,
        icon: String? = nil,
        isEnabled: Bool = true,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isEnabled = isEnabled
        self.isLoading = isLoading
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: GestySpacing.xs) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.8)
                } else {
                    if let icon = icon {
                        Image(systemName: icon)
                            .font(.system(size: 18, weight: .semibold))
                    }
                    Text(title)
                        .font(GestyTypography.bodyBold)
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: GestyCornerRadius.button)
                    .fill(isEnabled ? GestyColors.success : Color.gray.opacity(0.3))
            )
            .overlay(
                RoundedRectangle(cornerRadius: GestyCornerRadius.button)
                    .fill(
                        LinearGradient(
                            colors: [Color.white.opacity(0.2), Color.clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
            )
            .shadow(
                color: isEnabled ? GestyColors.success.opacity(0.3) : Color.clear,
                radius: 8,
                x: 0,
                y: 4
            )
        }
        .disabled(!isEnabled || isLoading)
        .animation(.easeInOut(duration: 0.2), value: isEnabled)
    }
}

// MARK: - Secondary Button

struct GestySecondaryButton: View {
    let title: String
    let icon: String?
    let color: Color
    let action: () -> Void
    
    init(
        _ title: String,
        icon: String? = nil,
        color: Color = GestyColors.success,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.color = color
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: GestySpacing.xs) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                }
                Text(title)
                    .font(GestyTypography.bodyBold)
            }
            .foregroundColor(color)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: GestyCornerRadius.button)
                    .stroke(color, lineWidth: 2)
                    .background(
                        RoundedRectangle(cornerRadius: GestyCornerRadius.button)
                            .fill(color.opacity(0.1))
                    )
            )
        }
    }
}

// MARK: - Skip Button

struct GestySkipButton: View {
    let title: String
    let action: () -> Void
    
    init(_ title: String = "Пропустить", action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(GestyTypography.bodyBold)
                .foregroundColor(GestyColors.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
        }
    }
}

// MARK: - Option Button

struct GestyOptionButton: View {
    let text: String
    let isSelected: Bool
    let isCorrect: Bool?
    let action: () -> Void
    
    init(
        _ text: String,
        isSelected: Bool = false,
        isCorrect: Bool? = nil,
        action: @escaping () -> Void
    ) {
        self.text = text
        self.isSelected = isSelected
        self.isCorrect = isCorrect
        self.action = action
    }
    
    private var backgroundColor: Color {
        if let isCorrect = isCorrect {
            return isCorrect ? GestyColors.success.opacity(0.15) : GestyColors.error.opacity(0.15)
        }
        return isSelected ? GestyColors.xp.opacity(0.1) : GestyColors.cardBackground
    }
    
    private var borderColor: Color {
        if let isCorrect = isCorrect {
            return isCorrect ? GestyColors.success : GestyColors.error
        }
        return isSelected ? GestyColors.xp : Color.gray.opacity(0.2)
    }
    
    private var textColor: Color {
        if let isCorrect = isCorrect {
            return isCorrect ? GestyColors.success : GestyColors.error
        }
        return isSelected ? GestyColors.xp : GestyColors.textPrimary
    }
    
    var body: some View {
        Button(action: action) {
            HStack {
                Text(text)
                    .font(GestyTypography.body)
                    .foregroundColor(textColor)
                    .multilineTextAlignment(.leading)
                Spacer()
                
                if let isCorrect = isCorrect {
                    Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(isCorrect ? GestyColors.success : GestyColors.error)
                        .font(.system(size: 24))
                }
            }
            .padding(GestySpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: GestyCornerRadius.medium)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: GestyCornerRadius.medium)
                    .stroke(borderColor, lineWidth: isSelected || isCorrect != nil ? 2 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Icon Button

struct GestyIconButton: View {
    let icon: String
    let size: CGFloat
    let color: Color
    let backgroundColor: Color
    let action: () -> Void
    
    init(
        icon: String,
        size: CGFloat = 44,
        color: Color = GestyColors.textPrimary,
        backgroundColor: Color = GestyColors.secondaryBackground,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.size = size
        self.color = color
        self.backgroundColor = backgroundColor
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundColor(color)
                .frame(width: size, height: size)
                .background(
                    Circle()
                        .fill(backgroundColor)
                )
        }
    }
}

// MARK: - Previews

#Preview("Buttons") {
    ScrollView {
        VStack(spacing: 20) {
            GestyPrimaryButton("Продолжить", icon: "arrow.right") {}
            GestyPrimaryButton("Загрузка", isLoading: true) {}
            GestyPrimaryButton("Недоступно", isEnabled: false) {}
            GestySecondaryButton("Альтернатива", icon: "camera") {}
            GestySkipButton {}
            
            VStack(spacing: 12) {
                GestyOptionButton("Привет", isSelected: false) {}
                GestyOptionButton("Здравствуйте", isSelected: true) {}
                GestyOptionButton("Правильно!", isCorrect: true) {}
                GestyOptionButton("Неправильно", isCorrect: false) {}
            }
            
            HStack(spacing: 16) {
                GestyIconButton(icon: "xmark") {}
                GestyIconButton(icon: "arrow.clockwise") {}
                GestyIconButton(icon: "camera.rotate") {}
            }
        }
        .padding()
    }
}
