import AppKit
import EyeRestCore
import SwiftUI

struct MenuBarPopoverView: View {
    private static let cachedAppIcon: NSImage? = NSApp.applicationIconImage

    @ObservedObject var engine: AppEngine
    let onOpenSettings: (SettingsTab) -> Void
    let onDismissPopover: () -> Void
    let onShowMoreMenu: () -> Void

    @State private var hoverGear = false
    @State private var hoverStats = false
    @State private var hoverMore = false

    var body: some View {
        VStack(spacing: 12) {
            headerBar
            timerCardsRow
            quickActionsStrip
            todaySummaryPill
            Divider().opacity(0.45)
            footerBar
        }
        .padding(14)
        .frame(width: 358)
    }

    private var headerBar: some View {
        HStack(spacing: 9) {
            if let icon = Self.cachedAppIcon {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 26, height: 26)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(Brand.name)
                        .font(.system(size: 13.5, weight: .semibold))
                    Circle()
                        .fill(statusDotColor)
                        .frame(width: 6.5, height: 6.5)
                }
                Text(engine.statusHeadline)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            TactilePillButton(
                title: "轻打扰",
                icon: engine.manualFocusMode ? "bell.slash.fill" : "bell.slash",
                gradient: engine.manualFocusMode ? AppAccents.focusGradient : nil,
                tint: .primary,
                horizontalPadding: 9,
                verticalPadding: 4.5,
                fontSize: 11,
                action: { engine.toggleManualFocusMode() }
            )
            .help("开启后到点只发通知，不弹全屏休息页")

            Button {
                onDismissPopover()
                onOpenSettings(.overview)
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(hoverGear ? .primary : .secondary)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.primary.opacity(hoverGear ? 0.12 : 0.055)))
            }
            .buttonStyle(.plain)
            .onHover { hoverGear = $0 }
            .help("打开设置 (⌘,)")
        }
    }

    private var timerCardsRow: some View {
        HStack(spacing: 10) {
            PopoverTimerCard(
                kind: .eye,
                enabled: engine.settings.eyeEnabled,
                isResting: engine.activeRest?.kind == .eye,
                subtitle: engine.isPaused ? "已暂停" : (engine.activeRest?.kind == .eye ? "休息中" : engine.settings.eyeMode.title),
                remaining: engine.eyeDisplayRemaining,
                progress: engine.eyeProgress,
                accent: AppAccents.eyeStart,
                gradient: AppAccents.eyeGradient,
                onStart: {
                    onDismissPopover()
                    engine.beginRest(kind: .eye)
                },
                onFinish: { engine.finishRest(kind: .eye, manually: true) },
                onExtend: { engine.extendActiveRest(by: 60) },
                onSnooze: { engine.snoozeRest(kind: .eye, seconds: 5 * 60) },
                onSkip: { engine.skipRest(kind: .eye) }
            )

            PopoverTimerCard(
                kind: .stand,
                enabled: engine.settings.standEnabled,
                isResting: engine.activeRest?.kind == .stand,
                subtitle: standSubtitle,
                remaining: engine.standDisplayRemaining,
                progress: engine.standProgress,
                accent: AppAccents.standStart,
                gradient: AppAccents.standGradient,
                onStart: {
                    onDismissPopover()
                    engine.beginRest(kind: .stand)
                },
                onFinish: { engine.finishRest(kind: .stand, manually: true) },
                onExtend: { engine.extendActiveRest(by: 60) },
                onSnooze: { engine.snoozeRest(kind: .stand, seconds: 5 * 60) },
                onSkip: { engine.skipRest(kind: .stand) }
            )
        }
    }

    private var standSubtitle: String {
        if engine.isPaused { return "已暂停" }
        if engine.activeRest?.kind == .stand { return "站立中" }
        if let completed = engine.lastStandCompletedAt, Date().timeIntervalSince(completed) < 90 {
            return "刚完成"
        }
        return engine.settings.standRoutine.title
    }

    private var quickActionsStrip: some View {
        HStack(spacing: 7) {
            if engine.isPaused {
                TactilePillButton(
                    title: "继续计时",
                    icon: "play.fill",
                    gradient: AppAccents.eyeGradient,
                    horizontalPadding: 10,
                    verticalPadding: 6.5,
                    fontSize: 11.5,
                    expand: true,
                    action: { engine.resumeFromPause() }
                )
            } else {
                TactilePillButton(
                    title: "暂停",
                    icon: "pause.fill",
                    tint: .primary,
                    horizontalPadding: 9,
                    verticalPadding: 6.5,
                    fontSize: 11.5,
                    expand: true,
                    action: { engine.pauseIndefinitely() }
                )
                .help("停止所有计时与提醒，直到手动点击继续")

                TactilePillButton(
                    title: "30 分",
                    icon: "clock",
                    tint: .primary,
                    horizontalPadding: 9,
                    verticalPadding: 6.5,
                    fontSize: 11.5,
                    expand: true,
                    action: { engine.pause(for: 30 * 60) }
                )
                .help("暂停 30 分钟后自动恢复计时")
            }

            TactilePillButton(
                title: "重置计时",
                icon: "arrow.counterclockwise",
                tint: .primary,
                horizontalPadding: 9,
                verticalPadding: 6.5,
                fontSize: 11.5,
                expand: true,
                action: { engine.resetAllTimers() }
            )
        }
    }

    private var todaySummaryPill: some View {
        Button {
            onDismissPopover()
            onOpenSettings(.stats)
        } label: {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(AppAccents.eyeStart)
                    Text("\(engine.todayStats.eyeDone)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                }

                Text("·")
                    .foregroundStyle(.quaternary)

                HStack(spacing: 4) {
                    Image(systemName: "figure.stand")
                        .font(.system(size: 10.5))
                        .foregroundStyle(AppAccents.standStart)
                    Text("\(engine.todayStats.standDone)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                    if engine.todayStats.standSeconds > 0 {
                        Text(TimeFormatting.formatHumanMinutes(engine.todayStats.standSeconds))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                if engine.streakDays > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.orange)
                        Text("\(engine.streakDays)天")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(hoverStats ? 0.075 : 0.045))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.primary.opacity(hoverStats ? 0.11 : 0.05), lineWidth: 0.8)
                    )
            )
        }
        .buttonStyle(.plain)
        .onHover { hoverStats = $0 }
    }

    private var footerBar: some View {
        HStack {
            Button {
                onDismissPopover()
                onOpenSettings(.overview)
            } label: {
                Label("偏好设置…", systemImage: "slider.horizontal.3")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(.plain)

            Spacer()

            Button(action: onShowMoreMenu) {
                HStack(spacing: 3) {
                    Text("更多")
                        .font(.system(size: 12))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                }
                .foregroundStyle(hoverMore ? .primary : .secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(hoverMore ? 0.08 : 0)))
            }
            .buttonStyle(.plain)
            .onHover { hoverMore = $0 }

            Button("退出") {
                NSApp.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            .padding(.leading, 8)
        }
    }

    private var statusDotColor: Color {
        if engine.isPaused || engine.isIdle || engine.automationDecision.isAutoPause {
            return .orange
        }
        if engine.activeRest != nil {
            return AppAccents.eyeStart
        }
        if engine.automationDecision.isLightDistraction {
            return .indigo
        }
        return .green
    }
}

private struct PopoverTimerCard: View {
    let kind: ReminderKind
    let enabled: Bool
    let isResting: Bool
    let subtitle: String
    let remaining: TimeInterval
    let progress: Double
    let accent: Color
    let gradient: LinearGradient
    let onStart: () -> Void
    let onFinish: () -> Void
    let onExtend: () -> Void
    let onSnooze: () -> Void
    let onSkip: () -> Void

    @State private var isHovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 8) {
                ZStack {
                    GradientProgressRing(
                        progress: enabled ? progress : 0,
                        gradient: gradient,
                        trackColor: accent.opacity(0.16),
                        lineWidth: 3.0
                    )
                    Image(systemName: kind.symbolName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(enabled ? accent : .secondary)
                }
                .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 1) {
                    Text(kind.shortTitle)
                        .font(.system(size: 12.5, weight: .semibold))
                    Text(enabled ? subtitle : "已关闭")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Text(enabled ? TimeFormatting.formatDuration(remaining) : "--:--")
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(enabled ? (isResting ? accent : .primary) : .secondary)

            HStack(spacing: 4) {
                if isResting {
                    microButton(title: "完成", icon: "checkmark", accent: accent, action: onFinish)
                    microButton(title: "+1m", icon: nil, action: onExtend)
                } else {
                    microButton(title: "立即", icon: "play.fill", accent: accent, disabled: !enabled, action: onStart)
                    microButton(title: "+5m", icon: nil, disabled: !enabled, action: onSnooze)
                    microButton(title: "跳过", icon: nil, disabled: !enabled, action: onSkip)
                }
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isResting ? accent.opacity(0.10) : Color.primary.opacity(0.042))
                RadialGradient(
                    colors: [accent.opacity(isResting ? 0.16 : 0.08), .clear],
                    center: .topLeading,
                    startRadius: 2,
                    endRadius: 110
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        isResting
                            ? accent.opacity(0.42)
                            : Color.primary.opacity(isHovering ? 0.14 : 0.07),
                        lineWidth: 1
                    )
            )
        )
        .onHover { isHovering = $0 }
    }

    private func microButton(
        title: String,
        icon: String?,
        accent: Color? = nil,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 2.5) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 8.5, weight: .bold))
                }
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
                    .lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                    .fill((accent ?? Color.primary).opacity(accent != nil ? 0.14 : 0.065))
            )
            .foregroundStyle(accent ?? .primary)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.4 : 1)
    }
}
