import SwiftUI

// MARK: - colors

struct GestyColors {
    static let primary = Color("Primary", bundle: nil)
    static let secondary = Color("Secondary", bundle: nil)
    
    static let success = Color(hex: "58CC02")
    static let warning = Color(hex: "FFC800")
    static let error = Color(hex: "FF4B4B")
    static let xp = Color(hex: "1CB0F6")
    static let streak = Color(hex: "FF9600")
    static let league = Color(hex: "CE82FF")
    
    static let background = Color(.systemBackground)
    static let secondaryBackground = Color(.secondarySystemBackground)
    static let tertiaryBackground = Color(.tertiarySystemBackground)
    static let cardBackground = Color(.secondarySystemGroupedBackground)
    
    static let textPrimary = Color(.label)
    static let textSecondary = Color(.secondaryLabel)
    static let textTertiary = Color(.tertiaryLabel)
    
    static let primaryGradient = LinearGradient(
        colors: [Color(hex: "58CC02"), Color(hex: "46A302")],
        startPoint: .top,
        endPoint: .bottom
    )
    
    static let goldGradient = LinearGradient(
        colors: [Color(hex: "FFD700"), Color(hex: "FFA500")],
        startPoint: .top,
        endPoint: .bottom
    )
    
    static let xpGradient = LinearGradient(
        colors: [Color(hex: "1CB0F6"), Color(hex: "0095D9")],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - typography

struct GestyTypography {
    static let largeTitle = Font.system(size: 34, weight: .bold, design: .rounded)
    static let title = Font.system(size: 28, weight: .bold, design: .rounded)
    static let title2 = Font.system(size: 22, weight: .semibold, design: .rounded)
    static let title3 = Font.system(size: 20, weight: .semibold, design: .rounded)
    
    static let body = Font.system(size: 17, weight: .regular, design: .rounded)
    static let bodyBold = Font.system(size: 17, weight: .semibold, design: .rounded)
    static let callout = Font.system(size: 16, weight: .regular, design: .rounded)
    
    static let caption = Font.system(size: 12, weight: .regular, design: .rounded)
    static let captionBold = Font.system(size: 12, weight: .semibold, design: .rounded)
    
    static let gesture = Font.system(size: 72, weight: .bold, design: .rounded)
    static let xpLabel = Font.system(size: 14, weight: .bold, design: .rounded)
    static let streakNumber = Font.system(size: 48, weight: .heavy, design: .rounded)
}


struct GestySpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 48
}

struct GestyCornerRadius {
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 28
    static let card: CGFloat = 20
    static let button: CGFloat = 14
}

// MARK: - Color Extension

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
