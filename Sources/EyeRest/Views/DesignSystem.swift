import AppKit
import EyeRestCore
import SwiftUI

// MARK: - Brand Accent Gradients

enum AppAccents {
    static let eyeStart = Color(red: 0.06, green: 0.56, blue: 0.68)
    static let eyeEnd = Color(red: 0.18, green: 0.76, blue: 0.72)
    static let eyeGradient = LinearGradient(colors: [eyeStart, eyeEnd], startPoint: .topLeading, endPoint: .bottomTrailing)

    static let standStart = Color(red: 0.16, green: 0.66, blue: 0.48)
    static let standEnd = Color(red: 0.42, green: 0.84, blue: 0.56)
    static let standGradient = LinearGradient(colors: [standStart, standEnd], startPoint: .topLeading, endPoint: .bottomTrailing)

    static let focusStart = Color(red: 0.36, green: 0.54, blue: 0.98)
    static let focusEnd = Color(red: 0.56, green: 0.44, blue: 0.96)
    static let focusGradient = LinearGradient(colors: [focusStart, focusEnd], startPoint: .topLeading, endPoint: .bottomTrailing)

    static let checkinStart = Color(red: 0.96, green: 0.52, blue: 0.22)
    static let checkinEnd = Color(red: 0.99, green: 0.72, blue: 0.32)
    static let checkinGradient = LinearGradient(colors: [checkinStart, checkinEnd], startPoint: .topLeading, endPoint: .bottomTrailing)
}

// MARK: - macOS System Settings Style Colorful Icon Badge

struct SettingsIconBadge: View {
    let symbol: String
    let topColor: Color
    let bottomColor: Color
    var size: CGFloat = 24

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(LinearGradient(colors: [topColor, bottomColor], startPoint: .top, endPoint: .bottom))
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                        .stroke(Color.white.opacity(0.28), lineWidth: 0.7)
                )
                .shadow(color: bottomColor.opacity(0.28), radius: 3, x: 0, y: 1.5)
            Image(systemName: symbol)
                .font(.system(size: size * 0.50, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Tactile Hover Pill Button

struct TactilePillButton: View {
    let title: String
    var icon: String? = nil
    var gradient: LinearGradient? = nil
    var tint: Color = .primary
    var isDarkSurface: Bool = false
    var horizontalPadding: CGFloat = 16
    var verticalPadding: CGFloat = 9
    var fontSize: CGFloat = 13
    var expand: Bool = false
    var disabled: Bool = false
    let action: () -> Void

    @State private var isHovering = false

    private var isPrimary: Bool { gradient != nil }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: fontSize - 1, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: fontSize, weight: isPrimary ? .semibold : .medium))
                    .lineLimit(1)
            }
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .frame(maxWidth: expand ? .infinity : nil)
            .background(backgroundLayer)
            .foregroundStyle(isPrimary ? Color.white : tint)
            .scaleEffect(isHovering && !disabled ? 1.02 : 1.0)
            .animation(.easeOut(duration: 0.14), value: isHovering)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.42 : 1.0)
        .onHover { hovering in
            isHovering = hovering
        }
    }

    @ViewBuilder
    private var backgroundLayer: some View {
        if let gradient {
            Capsule()
                .fill(gradient)
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white.opacity(isHovering ? 0.46 : 0.26), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(isHovering ? 0.22 : 0.12), radius: isHovering ? 12 : 8, x: 0, y: 4)
        } else {
            let baseOpacity: Double = isDarkSurface
                ? (isHovering ? 0.20 : 0.12)
                : (isHovering ? 0.13 : 0.075)
            Capsule()
                .fill(tint.opacity(baseOpacity))
                .overlay(
                    Capsule()
                        .strokeBorder(
                            isDarkSurface
                                ? Color.white.opacity(isHovering ? 0.22 : 0.12)
                                : Color.primary.opacity(isHovering ? 0.14 : 0.07),
                            lineWidth: 0.8
                        )
                )
        }
    }
}

// MARK: - Gradient Circular Progress Ring

struct GradientProgressRing: View {
    let progress: Double
    let gradient: LinearGradient
    let trackColor: Color
    let lineWidth: CGFloat
    var glowColor: Color? = nil

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, lineWidth: lineWidth)

            if let glowColor {
                Circle()
                    .trim(from: 0, to: CGFloat(min(1, max(0.015, progress))))
                    .stroke(
                        gradient,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .shadow(color: glowColor.opacity(0.45), radius: lineWidth * 1.4, x: 0, y: 0)
            } else {
                Circle()
                    .trim(from: 0, to: CGFloat(min(1, max(0.015, progress))))
                    .stroke(
                        gradient,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }
        }
    }
}
