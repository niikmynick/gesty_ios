import SwiftUI

// MARK: - Lesson Progress Bar

struct GestyLessonProgressBar: View {
    let progress: Double
    let total: Int
    let current: Int
    
    var body: some View {
        VStack(spacing: GestySpacing.xs) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Фон
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.15))
                        .frame(height: 16)
                    
                    // Прогресс
                    RoundedRectangle(cornerRadius: 8)
                        .fill(GestyColors.primaryGradient)
                        .frame(width: max(0, geometry.size.width * progress), height: 16)
                        .animation(.spring(response: 0.3), value: progress)
                }
            }
            .frame(height: 16)
        }
    }
}

// MARK: - Hearts

struct GestyHeartsView: View {
    let hearts: Int
    let maxHearts: Int
    
    init(hearts: Int, maxHearts: Int = 5) {
        self.hearts = hearts
        self.maxHearts = maxHearts
    }
    
    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: hearts > 0 ? "heart.fill" : "heart")
                .foregroundColor(hearts > 0 ? GestyColors.error : .gray)
                .font(.system(size: 18))
            
            Text("\(hearts)")
                .font(GestyTypography.bodyBold)
                .foregroundColor(hearts > 0 ? GestyColors.error : .gray)
        }
    }
}

// MARK: - Circular Progress

struct GestyCircularProgress: View {
    let progress: Double
    let size: CGFloat
    let lineWidth: CGFloat
    let color: Color
    
    init(
        progress: Double,
        size: CGFloat = 60,
        lineWidth: CGFloat = 6,
        color: Color = GestyColors.success
    ) {
        self.progress = progress
        self.size = size
        self.lineWidth = lineWidth
        self.color = color
    }
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.2), lineWidth: lineWidth)
            
            Circle()
                .trim(from: 0, to: progress)
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.5), value: progress)
            
            Text("\(Int(progress * 100))%")
                .font(GestyTypography.captionBold)
                .foregroundColor(color)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Unit Progress

struct GestyUnitProgressNode: View {
    let index: Int
    let isCompleted: Bool
    let isCurrent: Bool
    let isLocked: Bool
    let icon: String
    let action: () -> Void
    
    private var nodeColor: Color {
        if isCompleted { return GestyColors.success }
        if isCurrent { return GestyColors.xp }
        return Color.gray.opacity(0.3)
    }
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // Внешний круг
                Circle()
                    .fill(nodeColor)
                    .frame(width: 64, height: 64)
                    .shadow(color: nodeColor.opacity(0.3), radius: 8, y: 4)
                
                // Иконка
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white.opacity(0.7))
                } else if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(.white)
                }
                
                // Номер (мелкий бейдж)
                if !isLocked {
                    Text("\(index + 1)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(4)
                        .background(Circle().fill(Color.black.opacity(0.3)))
                        .offset(x: 22, y: -22)
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isLocked)
        .scaleEffect(isCurrent ? 1.1 : 1.0)
        .animation(.spring(response: 0.3), value: isCurrent)
    }
}

// MARK: - XP Reward Animation

struct GestyXPReward: View {
    let xp: Int
    @Binding var isVisible: Bool
    
    var body: some View {
        if isVisible {
            VStack(spacing: GestySpacing.xs) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 48))
                    .foregroundColor(GestyColors.xp)
                
                Text("+\(xp) XP")
                    .font(GestyTypography.title)
                    .foregroundColor(GestyColors.xp)
            }
            .padding(GestySpacing.xl)
            .background(
                RoundedRectangle(cornerRadius: GestyCornerRadius.xxl)
                    .fill(GestyColors.cardBackground)
                    .shadow(radius: 20)
            )
            .transition(.scale.combined(with: .opacity))
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    withAnimation(.spring()) {
                        isVisible = false
                    }
                }
            }
        }
    }
}

// MARK: - Result Banner

struct GestyResultBanner: View {
    let isCorrect: Bool
    let message: String
    let correctAnswer: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: GestySpacing.xs) {
            HStack {
                Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: 24))
                
                Text(isCorrect ? "Правильно!" : "Неправильно")
                    .font(GestyTypography.bodyBold)
                
                Spacer()
            }
            
            if !isCorrect, let correctAnswer = correctAnswer {
                Text("Правильный ответ: \(correctAnswer)")
                    .font(GestyTypography.caption)
                    .opacity(0.9)
            }
            
            if !message.isEmpty {
                Text(message)
                    .font(GestyTypography.caption)
                    .opacity(0.8)
            }
        }
        .foregroundColor(.white)
        .padding(GestySpacing.md)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: GestyCornerRadius.medium)
                .fill(isCorrect ? GestyColors.success : GestyColors.error)
        )
    }
}

// MARK: - Previews

#Preview("Progress Components") {
    ScrollView {
        VStack(spacing: 24) {
            GestyLessonProgressBar(progress: 0.6, total: 10, current: 6)
            
            HStack {
                GestyHeartsView(hearts: 3)
                Spacer()
                GestyHeartsView(hearts: 0)
            }
            
            HStack(spacing: 20) {
                GestyCircularProgress(progress: 0.75)
                GestyCircularProgress(progress: 0.3, color: GestyColors.xp)
                GestyCircularProgress(progress: 1.0, color: GestyColors.streak)
            }
            
            HStack(spacing: 16) {
                GestyUnitProgressNode(index: 0, isCompleted: true, isCurrent: false, isLocked: false, icon: "hand.raised") {}
                GestyUnitProgressNode(index: 1, isCompleted: false, isCurrent: true, isLocked: false, icon: "hand.wave") {}
                GestyUnitProgressNode(index: 2, isCompleted: false, isCurrent: false, isLocked: true, icon: "hands.clap") {}
            }
            
            GestyResultBanner(isCorrect: true, message: "+10 XP", correctAnswer: nil)
            GestyResultBanner(isCorrect: false, message: "", correctAnswer: "Б")
        }
        .padding()
    }
}
