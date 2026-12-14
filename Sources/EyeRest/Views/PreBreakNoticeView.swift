import EyeRestCore
import SwiftUI

struct PreBreakNoticeView: View {
    let notice: PreBreakNoticeState
    let now: Date
    let onSnooze: () -> Void
    let onSkip: () -> Void
    let onStartNow: () -> Void
    let onDismiss: () -> Void

    @State private var hoverDismiss = false

    private var remaining: Int {
        notice.remainingSeconds(at: now)
    }

    private var progress: Double {
        guard notice.totalNoticeSeconds > 0 else { return 0 }
        return min(1, max(0, Double(remaining) / Double(notice.totalNoticeSeconds)))
    }

    private var accentGradient: LinearGradient {
        notice.kind == .eye ? AppAccents.eyeGradient : AppAccents.standGradient
    }

    private var accentColor: Color {
        notice.kind == .eye ? AppAccents.eyeStart : AppAccents.standStart
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 11) {
                // Animated mini circular countdown badge
                ZStack {
                    GradientProgressRing(
                        progress: progress,
                        gradient: accentGradient,
                        trackColor: accentColor.opacity(0.18),
                        lineWidth: 3.2,
                        glowColor: accentColor
                    )
                    .animation(.linear(duration: 0.9), value: remaining)

                    Text("\(remaining)")
                        .font(.system(size: 13.5, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(accentColor)
                }
                .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Image(systemName: notice.kind.symbolName)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(accentColor)
                        Text("\(notice.kind.title)即将开始")
                            .font(.system(size: 13.5, weight: .semibold))
                    }
                    Text("休息 \(TimeFormatting.formatHumanMinutes(notice.restDurationSeconds)) · 可先收尾手头输入")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(width: 21, height: 21)
                        .background(Circle().fill(Color.primary.opacity(hoverDismiss ? 0.14 : 0.06)))
                }
                .buttonStyle(.plain)
                .onHover { hoverDismiss = $0 }
                .help("隐藏本次预告")
            }

            HStack(spacing: 7) {
                TactilePillButton(
                    title: "推迟 5 分",
                    tint: .primary,
                    horizontalPadding: 11,
                    verticalPadding: 5.5,
                    fontSize: 11.5,
                    action: onSnooze
                )
                TactilePillButton(
                    title: "跳过",
                    tint: .secondary,
                    horizontalPadding: 11,
                    verticalPadding: 5.5,
                    fontSize: 11.5,
                    action: onSkip
                )
                Spacer()
                TactilePillButton(
                    title: "立即开始",
                    icon: "play.fill",
                    gradient: accentGradient,
                    horizontalPadding: 12,
                    verticalPadding: 5.5,
                    fontSize: 11.5,
                    action: onStartNow
                )
            }
        }
        .padding(.horizontal, 15)
        .padding(.top, 13)
        .padding(.bottom, 12)
        .frame(width: 326)
        .overlay(alignment: .bottom) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.primary.opacity(0.06))
                    Rectangle()
                        .fill(accentGradient)
                        .frame(width: max(4, geo.size.width * CGFloat(progress)))
                        .animation(.linear(duration: 0.9), value: remaining)
                }
            }
            .frame(height: 3)
        }
        .background(
            ZStack {
                VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                Color(nsColor: .windowBackgroundColor).opacity(0.42)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.32), Color.primary.opacity(0.10)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: .black.opacity(0.22), radius: 22, x: 0, y: 10)
    }
}
