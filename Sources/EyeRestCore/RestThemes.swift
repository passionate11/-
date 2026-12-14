import SwiftUI

public struct RestThemePalette: Sendable {
    public let style: RestStyle
    public let isDark: Bool
    public let backdropTop: Color
    public let backdropMid: Color
    public let backdropBottom: Color
    public let orbPrimary: Color
    public let orbSecondary: Color
    public let orbWarm: Color
    public let cardTint: Color
    public let cardTopBorder: Color
    public let cardBottomBorder: Color
    public let primaryText: Color
    public let secondaryText: Color
    public let accent: Color
    public let accentEnd: Color
    public let cornerRadius: CGFloat

    public var auraColor: Color { orbPrimary }
    public var cardBorder: Color { cardTopBorder }

    public var accentGradient: LinearGradient {
        LinearGradient(colors: [accent, accentEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    public static func palette(for style: RestStyle) -> RestThemePalette {
        switch style {
        case .breath:
            // Glacial Mist & Pearl Liquid Glass
            return RestThemePalette(
                style: .breath,
                isDark: false,
                backdropTop: Color(red: 0.90, green: 0.96, blue: 0.98),
                backdropMid: Color(red: 0.85, green: 0.93, blue: 0.96),
                backdropBottom: Color(red: 0.80, green: 0.91, blue: 0.94),
                orbPrimary: Color(red: 0.14, green: 0.66, blue: 0.78),
                orbSecondary: Color(red: 0.42, green: 0.76, blue: 0.95),
                orbWarm: Color(red: 0.56, green: 0.88, blue: 0.80),
                cardTint: Color.white.opacity(0.64),
                cardTopBorder: Color.white.opacity(0.95),
                cardBottomBorder: Color(red: 0.12, green: 0.48, blue: 0.58).opacity(0.16),
                primaryText: Color(red: 0.07, green: 0.14, blue: 0.19),
                secondaryText: Color(red: 0.27, green: 0.38, blue: 0.44),
                accent: Color(red: 0.06, green: 0.55, blue: 0.68),
                accentEnd: Color(red: 0.18, green: 0.74, blue: 0.72),
                cornerRadius: 30
            )
        case .forest:
            // Deep Botanical Pine & Dappled Sunbeam
            return RestThemePalette(
                style: .forest,
                isDark: true,
                backdropTop: Color(red: 0.06, green: 0.14, blue: 0.12),
                backdropMid: Color(red: 0.05, green: 0.11, blue: 0.10),
                backdropBottom: Color(red: 0.03, green: 0.08, blue: 0.08),
                orbPrimary: Color(red: 0.24, green: 0.74, blue: 0.56),
                orbSecondary: Color(red: 0.14, green: 0.52, blue: 0.46),
                orbWarm: Color(red: 0.82, green: 0.78, blue: 0.44),
                cardTint: Color(red: 0.09, green: 0.19, blue: 0.16).opacity(0.62),
                cardTopBorder: Color(red: 0.62, green: 0.94, blue: 0.78).opacity(0.30),
                cardBottomBorder: Color(red: 0.24, green: 0.62, blue: 0.48).opacity(0.10),
                primaryText: Color(red: 0.93, green: 0.98, blue: 0.95),
                secondaryText: Color(red: 0.68, green: 0.83, blue: 0.76),
                accent: Color(red: 0.34, green: 0.82, blue: 0.62),
                accentEnd: Color(red: 0.62, green: 0.90, blue: 0.66),
                cornerRadius: 30
            )
        case .pixel:
            // Cozy Lo-Fi Twilight Window (Indigo Dusk & Sunset Apricot)
            return RestThemePalette(
                style: .pixel,
                isDark: true,
                backdropTop: Color(red: 0.09, green: 0.10, blue: 0.21),
                backdropMid: Color(red: 0.13, green: 0.13, blue: 0.26),
                backdropBottom: Color(red: 0.08, green: 0.09, blue: 0.18),
                orbPrimary: Color(red: 0.46, green: 0.58, blue: 0.98),
                orbSecondary: Color(red: 0.72, green: 0.48, blue: 0.88),
                orbWarm: Color(red: 0.98, green: 0.64, blue: 0.48),
                cardTint: Color(red: 0.12, green: 0.14, blue: 0.26).opacity(0.72),
                cardTopBorder: Color(red: 0.70, green: 0.80, blue: 1.0).opacity(0.36),
                cardBottomBorder: Color(red: 0.98, green: 0.68, blue: 0.56).opacity(0.16),
                primaryText: Color(red: 0.96, green: 0.97, blue: 1.0),
                secondaryText: Color(red: 0.74, green: 0.79, blue: 0.93),
                accent: Color(red: 0.50, green: 0.68, blue: 1.0),
                accentEnd: Color(red: 0.96, green: 0.66, blue: 0.58),
                cornerRadius: 16
            )
        case .toy:
            // Velvety Warm Apricot & Rose-Cream Horizon (Elevated Soft Clay)
            return RestThemePalette(
                style: .toy,
                isDark: false,
                backdropTop: Color(red: 0.99, green: 0.94, blue: 0.89),
                backdropMid: Color(red: 0.98, green: 0.91, blue: 0.88),
                backdropBottom: Color(red: 0.95, green: 0.88, blue: 0.87),
                orbPrimary: Color(red: 0.98, green: 0.58, blue: 0.40),
                orbSecondary: Color(red: 0.95, green: 0.66, blue: 0.72),
                orbWarm: Color(red: 0.99, green: 0.82, blue: 0.52),
                cardTint: Color.white.opacity(0.68),
                cardTopBorder: Color.white.opacity(0.96),
                cardBottomBorder: Color(red: 0.88, green: 0.48, blue: 0.34).opacity(0.18),
                primaryText: Color(red: 0.22, green: 0.13, blue: 0.11),
                secondaryText: Color(red: 0.47, green: 0.35, blue: 0.32),
                accent: Color(red: 0.90, green: 0.42, blue: 0.28),
                accentEnd: Color(red: 0.96, green: 0.60, blue: 0.36),
                cornerRadius: 32
            )
        case .night:
            // Zero-Glare Midnight Obsidian & Warm Candlelight Amber
            return RestThemePalette(
                style: .night,
                isDark: true,
                backdropTop: Color(red: 0.05, green: 0.06, blue: 0.10),
                backdropMid: Color(red: 0.04, green: 0.05, blue: 0.09),
                backdropBottom: Color(red: 0.03, green: 0.03, blue: 0.06),
                orbPrimary: Color(red: 0.90, green: 0.64, blue: 0.34),
                orbSecondary: Color(red: 0.36, green: 0.46, blue: 0.78),
                orbWarm: Color(red: 0.84, green: 0.52, blue: 0.32),
                cardTint: Color(red: 0.09, green: 0.10, blue: 0.15).opacity(0.70),
                cardTopBorder: Color.white.opacity(0.16),
                cardBottomBorder: Color.white.opacity(0.05),
                primaryText: Color(red: 0.94, green: 0.93, blue: 0.90),
                secondaryText: Color(red: 0.66, green: 0.67, blue: 0.72),
                accent: Color(red: 0.92, green: 0.66, blue: 0.36),
                accentEnd: Color(red: 0.96, green: 0.78, blue: 0.48),
                cornerRadius: 28
            )
        }
    }
}
