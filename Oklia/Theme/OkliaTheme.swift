import SwiftUI

enum AppearancePreference: String, Codable, CaseIterable {
    case darkroom
    case galleryLight

    var colorScheme: ColorScheme {
        switch self {
        case .darkroom:
            return .dark
        case .galleryLight:
            return .light
        }
    }
}

struct OkliaPalette {
    let isDark: Bool

    var appSurface: Color {
        isDark ? Color(red: 13/255, green: 13/255, blue: 15/255) : Color.white
    }

    var cardSurface: Color {
        isDark ? Color(red: 21/255, green: 21/255, blue: 24/255) : Color(red: 247/255, green: 247/255, blue: 249/255)
    }

    var recessedWell: Color {
        isDark ? Color.white.opacity(0.075) : Color(red: 13/255, green: 13/255, blue: 15/255).opacity(0.055)
    }

    var hairline: Color {
        isDark ? Color.white.opacity(0.09) : Color(red: 13/255, green: 13/255, blue: 15/255).opacity(0.08)
    }

    var primaryInk: Color {
        isDark ? Color(red: 250/255, green: 250/255, blue: 252/255) : Color(red: 13/255, green: 13/255, blue: 15/255)
    }

    var secondaryInk: Color {
        isDark ? Color(red: 142/255, green: 142/255, blue: 150/255) : Color(red: 104/255, green: 104/255, blue: 112/255)
    }

    var accentBackground: Color {
        primaryInk
    }

    var accentForeground: Color {
        appSurface
    }

    var danger: Color {
        isDark ? Color(red: 1.0, green: 69/255, blue: 58/255) : Color(red: 1.0, green: 59/255, blue: 48/255)
    }

    var braunSignal: Color {
        Color(red: 232/255, green: 74/255, blue: 39/255)
    }
}

enum OkliaSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
}

struct EditorialCardModifier: ViewModifier {
    let palette: OkliaPalette

    func body(content: Content) -> some View {
        content
            .background(palette.cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(palette.hairline, lineWidth: 0.5)
            )
    }
}

extension View {
    func okliaCard(_ palette: OkliaPalette) -> some View {
        modifier(EditorialCardModifier(palette: palette))
    }
}
