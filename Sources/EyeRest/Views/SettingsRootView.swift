import AppKit
import EyeRestCore
import SwiftUI

struct SettingsRootView: View {
    @ObservedObject var engine: AppEngine
    @State private var showingKeywordSheet = false
    @State private var hoveredTab: SettingsTab?

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 222)
                .frame(maxHeight: .infinity)
                .background(
                    ZStack {
                        VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                        Color(nsColor: .windowBackgroundColor).opacity(0.35)
                    }
                )

            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(width: 1)

            detailContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(minWidth: 860, minHeight: 590)
        .sheet(isPresented: $showingKeywordSheet) {
            AutomationKeywordEditorSheet(engine: engine)
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Room for macOS window traffic lights
            Spacer().frame(height: 36)

            // Branded header
            HStack(spacing: 11) {
                if let icon = NSApp.applicationIconImage {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 38, height: 38)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .shadow(color: AppAccents.eyeStart.opacity(0.24), radius: 6, x: 0, y: 3)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(Brand.name)
                        .font(.system(size: 15.5, weight: .semibold))
                    HStack(spacing: 5) {
                        Circle()
                            .fill(engine.isPaused || engine.isIdle ? Color.orange : Color.green)
                            .frame(width: 6, height: 6)
                        Text(engine.statusHeadline)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 12)

            // Compact rhythm pill
            HStack(spacing: 6) {
                Image(systemName: "eye")
                    .font(.system(size: 10))
                    .foregroundStyle(AppAccents.eyeStart)
                Text("\(engine.settings.eyeFocusSeconds / 60)m/\(engine.settings.eyeRestSeconds)s")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Spacer()
                Image(systemName: "figure.stand")
                    .font(.system(size: 10.5))
                    .foregroundStyle(AppAccents.standStart)
                Text("\(engine.settings.standIntervalSeconds / 60)m/\(engine.settings.standDurationSeconds / 60)m")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .monospacedDigit()
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6.5)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            )
            .padding(.horizontal, 12)
            .padding(.bottom, 14)

            // Navigation items
            VStack(spacing: 3) {
                ForEach(SettingsTab.allCases) { tab in
                    let isSelected = engine.selectedSettingsTab == tab
                    let isHovered = hoveredTab == tab
                    Button {
                        engine.selectedSettingsTab = tab
                    } label: {
                        HStack(spacing: 10) {
                            tabBadge(for: tab)
                            Text(tab.title)
                                .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                                .foregroundStyle(isSelected ? Color.primary : Color.primary.opacity(0.84))
                            Spacer()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                .fill(
                                    isSelected
                                        ? Color.accentColor.opacity(0.15)
                                        : (isHovered ? Color.primary.opacity(0.055) : Color.clear)
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                                .strokeBorder(isSelected ? Color.accentColor.opacity(0.24) : .clear, lineWidth: 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                    .onHover { inside in
                        hoveredTab = inside ? tab : (hoveredTab == tab ? nil : hoveredTab)
                    }
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            Divider().opacity(0.45)

            HStack {
                Text("v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.2.0")")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("检查更新") {
                    engine.checkForUpdates()
                }
                .buttonStyle(.plain)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
        }
    }

    private func tabBadge(for tab: SettingsTab) -> some View {
        switch tab {
        case .overview:
            SettingsIconBadge(symbol: tab.symbolName, topColor: Color(red: 0.24, green: 0.56, blue: 0.98), bottomColor: Color(red: 0.14, green: 0.42, blue: 0.88), size: 22)
        case .eye:
            SettingsIconBadge(symbol: tab.symbolName, topColor: AppAccents.eyeEnd, bottomColor: AppAccents.eyeStart, size: 22)
        case .stand:
            SettingsIconBadge(symbol: tab.symbolName, topColor: AppAccents.standEnd, bottomColor: AppAccents.standStart, size: 22)
        case .display:
            SettingsIconBadge(symbol: tab.symbolName, topColor: Color(red: 0.96, green: 0.58, blue: 0.34), bottomColor: Color(red: 0.86, green: 0.36, blue: 0.28), size: 22)
        case .automation:
            SettingsIconBadge(symbol: tab.symbolName, topColor: Color(red: 0.58, green: 0.44, blue: 0.96), bottomColor: Color(red: 0.40, green: 0.32, blue: 0.86), size: 22)
        case .stats:
            SettingsIconBadge(symbol: tab.symbolName, topColor: Color(red: 0.22, green: 0.72, blue: 0.74), bottomColor: Color(red: 0.12, green: 0.52, blue: 0.62), size: 22)
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        switch engine.selectedSettingsTab {
        case .overview:
            OverviewSettingsTab(engine: engine)
        case .eye:
            EyeSettingsTab(engine: engine)
        case .stand:
            StandSettingsTab(engine: engine)
        case .display:
            DisplaySettingsTab(engine: engine)
        case .automation:
            AutomationSettingsTab(engine: engine, onEditKeywords: { showingKeywordSheet = true })
        case .stats:
            StatsSettingsTab(engine: engine)
        }
    }
}

// MARK: - Shared Form Helpers

struct SettingsPageHeader: View {
    let title: String
    let subtitle: String
    var badge: SettingsIconBadge? = nil

    var body: some View {
        HStack(spacing: 12) {
            if let badge {
                badge
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                Text(subtitle)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.bottom, 4)
    }
}

struct SettingsCard<Content: View>: View {
    let title: String?
    let icon: String?
    let iconColors: (Color, Color)?
    @ViewBuilder let content: Content

    init(
        _ title: String? = nil,
        icon: String? = nil,
        iconColors: (Color, Color)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.iconColors = iconColors
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                HStack(spacing: 7) {
                    if let icon, let colors = iconColors {
                        SettingsIconBadge(symbol: icon, topColor: colors.0, bottomColor: colors.1, size: 19)
                    }
                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.leading, 3)
            }
            VStack(alignment: .leading, spacing: 12) {
                content
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.primary.opacity(0.075), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.03), radius: 8, x: 0, y: 2)
            )
        }
    }
}

struct SettingToggleRow: View {
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool
    var disabled: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
        .disabled(disabled)
        .opacity(disabled ? 0.55 : 1.0)
    }
}

struct DurationEditorRow: View {
    let label: String
    let seconds: Int
    let minSeconds: Int
    let maxSeconds: Int
    let presets: [(label: String, seconds: Int)]
    let onChange: (Int) -> Void

    private var minutesBinding: Binding<Int> {
        Binding(
            get: { seconds / 60 },
            set: { newMin in
                let clamped = min(max(newMin * 60 + (seconds % 60), minSeconds), maxSeconds)
                onChange(clamped)
            }
        )
    }

    private var secondsBinding: Binding<Int> {
        Binding(
            get: { seconds % 60 },
            set: { newSec in
                let clamped = min(max((seconds / 60) * 60 + newSec, minSeconds), maxSeconds)
                onChange(clamped)
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.system(size: 13, weight: .medium))
                Spacer()
                HStack(spacing: 6) {
                    TextField("", value: minutesBinding, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 58)
                    Text("分")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                    TextField("", value: secondsBinding, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 50)
                    Text("秒")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                }
            }

            if !presets.isEmpty {
                HStack(spacing: 6) {
                    ForEach(presets, id: \.seconds) { preset in
                        let selected = preset.seconds == seconds
                        Button {
                            onChange(preset.seconds)
                        } label: {
                            Text(preset.label)
                                .font(.system(size: 11, weight: selected ? .semibold : .medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(selected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05))
                                )
                                .foregroundStyle(selected ? Color.accentColor : .secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }
            }
        }
    }
}

// MARK: - 1. Overview Tab

private struct OverviewSettingsTab: View {
    @ObservedObject var engine: AppEngine

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SettingsPageHeader(
                    title: "今日概览",
                    subtitle: "眼睛远眺与站立活动独立计时，所有修改即时生效。",
                    badge: SettingsIconBadge(
                        symbol: "square.grid.2x2",
                        topColor: Color(red: 0.24, green: 0.56, blue: 0.98),
                        bottomColor: Color(red: 0.14, green: 0.42, blue: 0.88),
                        size: 32
                    )
                )

                // Dual hero ring countdown cards
                HStack(spacing: 14) {
                    overviewTimerCard(
                        title: "眼睛休息",
                        badge: engine.settings.eyeMode.title,
                        symbol: "eye",
                        accent: AppAccents.eyeStart,
                        gradient: AppAccents.eyeGradient,
                        enabled: engine.settings.eyeEnabled,
                        remaining: engine.eyeDisplayRemaining,
                        progress: engine.eyeProgress,
                        detail: "专注 \(TimeFormatting.formatDuration(TimeInterval(engine.settings.eyeFocusSeconds))) · 休息 \(TimeFormatting.formatDuration(TimeInterval(engine.settings.eyeRestSeconds)))",
                        onStart: { engine.beginRest(kind: .eye) },
                        onSnooze: { engine.snoozeRest(kind: .eye) }
                    )

                    overviewTimerCard(
                        title: "站立活动",
                        badge: engine.settings.standRoutine.title,
                        symbol: "figure.stand",
                        accent: AppAccents.standStart,
                        gradient: AppAccents.standGradient,
                        enabled: engine.settings.standEnabled,
                        remaining: engine.standDisplayRemaining,
                        progress: engine.standProgress,
                        detail: "间隔 \(TimeFormatting.formatHumanMinutes(engine.settings.standIntervalSeconds)) · 站立 \(TimeFormatting.formatHumanMinutes(engine.settings.standDurationSeconds))",
                        onStart: { engine.beginRest(kind: .stand) },
                        onSnooze: { engine.snoozeRest(kind: .stand) }
                    )
                }

                // Today's rhythm metrics + quick controls
                SettingsCard("今日节奏", icon: "sparkles", iconColors: (AppAccents.eyeEnd, AppAccents.eyeStart)) {
                    HStack(spacing: 12) {
                        metricTile(icon: "eye.fill", tint: AppAccents.eyeStart, label: "护眼完成", value: "\(engine.todayStats.eyeDone) 次")
                        metricTile(icon: "figure.stand", tint: AppAccents.standStart, label: "站立完成", value: "\(engine.todayStats.standDone) 次")
                        metricTile(icon: "clock.fill", tint: Color(red: 0.95, green: 0.62, blue: 0.24), label: "站立时长", value: TimeFormatting.formatHumanMinutes(engine.todayStats.standSeconds))
                        metricTile(icon: "flame.fill", tint: .orange, label: "连续达标", value: "\(engine.streakDays) 天")
                    }

                    Divider().opacity(0.45)

                    HStack(spacing: 9) {
                        if engine.isPaused {
                            TactilePillButton(
                                title: "继续计时",
                                icon: "play.fill",
                                gradient: AppAccents.eyeGradient,
                                horizontalPadding: 14,
                                verticalPadding: 7,
                                fontSize: 12.5,
                                action: { engine.resumeFromPause() }
                            )
                        } else {
                            TactilePillButton(
                                title: "暂停",
                                icon: "pause.fill",
                                tint: .primary,
                                horizontalPadding: 13,
                                verticalPadding: 7,
                                fontSize: 12.5,
                                action: { engine.pauseIndefinitely() }
                            )

                            TactilePillButton(
                                title: "暂停 30 分钟",
                                icon: "clock",
                                tint: .primary,
                                horizontalPadding: 13,
                                verticalPadding: 7,
                                fontSize: 12.5,
                                action: { engine.pause(for: 30 * 60) }
                            )
                        }

                        TactilePillButton(
                            title: "重置计时",
                            icon: "arrow.counterclockwise",
                            tint: .primary,
                            horizontalPadding: 13,
                            verticalPadding: 7,
                            fontSize: 12.5,
                            action: { engine.resetAllTimers() }
                        )

                        TactilePillButton(
                            title: engine.manualFocusMode ? "关闭轻打扰" : "轻打扰",
                            icon: engine.manualFocusMode ? "bell.slash.fill" : "bell.slash",
                            gradient: engine.manualFocusMode ? AppAccents.focusGradient : nil,
                            tint: .primary,
                            horizontalPadding: 13,
                            verticalPadding: 7,
                            fontSize: 12.5,
                            action: { engine.toggleManualFocusMode() }
                        )

                        Spacer()
                    }
                }

                // Quick setup profiles
                SettingsCard("一键节奏方案", icon: "wand.and.stars", iconColors: (Color(red: 0.56, green: 0.44, blue: 0.96), Color(red: 0.36, green: 0.34, blue: 0.88))) {
                    HStack(spacing: 10) {
                        ProfileCardButton(
                            title: "均衡护眼",
                            desc: "20-20-20 + 每 2h 站 20m",
                            icon: "leaf.fill",
                            colors: (AppAccents.standEnd, AppAccents.standStart)
                        ) { engine.applyQuickProfile("balanced") }

                        ProfileCardButton(
                            title: "番茄专注",
                            desc: "25/5 番茄 + 每 2h 站 15m",
                            icon: "timer",
                            colors: (Color(red: 0.96, green: 0.56, blue: 0.32), Color(red: 0.86, green: 0.34, blue: 0.28))
                        ) { engine.applyQuickProfile("pomodoro") }

                        ProfileCardButton(
                            title: "久坐打断",
                            desc: "20-20-20 + 每 1h 站 10m",
                            icon: "figure.walk",
                            colors: (AppAccents.eyeEnd, AppAccents.eyeStart)
                        ) { engine.applyQuickProfile("stand") }

                        ProfileCardButton(
                            title: "调试 10 秒",
                            desc: "10s 专注 / 10s 休息体验",
                            icon: "wrench.and.screwdriver.fill",
                            colors: (Color(red: 0.52, green: 0.56, blue: 0.66), Color(red: 0.36, green: 0.40, blue: 0.50))
                        ) { engine.applyQuickProfile("debug") }
                    }
                }

                if let msg = engine.updateStatusMessage {
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.secondary)
                        Text(msg)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 4)
                }
            }
            .padding(24)
        }
    }

    private func overviewTimerCard(
        title: String,
        badge: String,
        symbol: String,
        accent: Color,
        gradient: LinearGradient,
        enabled: Bool,
        remaining: TimeInterval,
        progress: Double,
        detail: String,
        onStart: @escaping () -> Void,
        onSnooze: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Text(enabled ? badge : "已关闭")
                    .font(.system(size: 11, weight: .semibold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(Capsule().fill(accent.opacity(0.14)))
                    .foregroundStyle(accent)
            }

            HStack(spacing: 16) {
                ZStack {
                    GradientProgressRing(
                        progress: enabled ? progress : 0,
                        gradient: gradient,
                        trackColor: accent.opacity(0.15),
                        lineWidth: 5.5,
                        glowColor: accent
                    )
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(enabled ? accent : .secondary)
                }
                .frame(width: 58, height: 58)

                VStack(alignment: .leading, spacing: 4) {
                    Text(enabled ? TimeFormatting.formatDuration(remaining) : "--:--")
                        .font(.system(size: 32, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(enabled ? .primary : .secondary)

                    Text(detail)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            HStack(spacing: 8) {
                TactilePillButton(
                    title: "立即开始",
                    icon: "play.fill",
                    gradient: gradient,
                    horizontalPadding: 12,
                    verticalPadding: 6,
                    fontSize: 12,
                    disabled: !enabled,
                    action: onStart
                )
                TactilePillButton(
                    title: "稍后 5 分钟",
                    tint: .primary,
                    horizontalPadding: 12,
                    verticalPadding: 6,
                    fontSize: 12,
                    disabled: !enabled,
                    action: onSnooze
                )
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
                RadialGradient(
                    colors: [accent.opacity(0.10), .clear],
                    center: .topLeading,
                    startRadius: 4,
                    endRadius: 180
                )
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.035), radius: 10, x: 0, y: 3)
        )
    }

    private func metricTile(icon: String, tint: Color, label: String, value: String) -> some View {
        HStack(spacing: 9) {
            ZStack {
                Circle().fill(tint.opacity(0.14))
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ProfileCardButton: View {
    let title: String
    let desc: String
    let icon: String
    let colors: (Color, Color)
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                SettingsIconBadge(symbol: icon, topColor: colors.0, bottomColor: colors.1, size: 26)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(desc)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 114, maxHeight: 114, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(isHovering ? 0.065 : 0.038))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.primary.opacity(isHovering ? 0.14 : 0.07), lineWidth: 1)
                    )
            )
            .scaleEffect(isHovering ? 1.015 : 1.0)
            .animation(.easeOut(duration: 0.14), value: isHovering)
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}

// MARK: - 2. Eye Settings Tab

private struct EyeSettingsTab: View {
    @ObservedObject var engine: AppEngine

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SettingsPageHeader(
                    title: "眼睛休息",
                    subtitle: "遵循 20-20-20 护眼法则或番茄工作法，定期把焦距从屏幕里移开。",
                    badge: SettingsIconBadge(symbol: "eye", topColor: AppAccents.eyeEnd, bottomColor: AppAccents.eyeStart, size: 32)
                )

                SettingsCard {
                    SettingToggleRow(
                        title: "启用眼睛休息提醒",
                        isOn: Binding(
                            get: { engine.settings.eyeEnabled },
                            set: { val in engine.updateSettings { $0.eyeEnabled = val } }
                        )
                    )

                    Divider().opacity(0.45)

                    HStack {
                        Text("护眼模式")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Picker("", selection: Binding(
                            get: { engine.settings.eyeMode },
                            set: { mode in engine.updateSettings { $0.applyEyePreset(mode) } }
                        )) {
                            ForEach(EyeMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 260)
                    }

                    Text(engine.settings.eyeMode.subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                SettingsCard("自定义时长", icon: "clock", iconColors: (AppAccents.eyeEnd, AppAccents.eyeStart)) {
                    DurationEditorRow(
                        label: "专注时长",
                        seconds: engine.settings.eyeFocusSeconds,
                        minSeconds: 10,
                        maxSeconds: 8 * 3600,
                        presets: [
                            ("15 分", 15 * 60),
                            ("20 分", 20 * 60),
                            ("23 分", 23 * 60),
                            ("25 分", 25 * 60),
                            ("30 分", 30 * 60)
                        ]
                    ) { newVal in
                        engine.updateSettings {
                            $0.eyeFocusSeconds = newVal
                            if newVal != 20 * 60 && newVal != 25 * 60 { $0.eyeMode = .custom }
                        }
                    }

                    Divider().opacity(0.45)

                    DurationEditorRow(
                        label: "每次休息时长",
                        seconds: engine.settings.eyeRestSeconds,
                        minSeconds: 10,
                        maxSeconds: 3600,
                        presets: [
                            ("20 秒", 20),
                            ("30 秒", 30),
                            ("1 分钟", 60),
                            ("5 分钟", 5 * 60)
                        ]
                    ) { newVal in
                        engine.updateSettings {
                            $0.eyeRestSeconds = newVal
                            if newVal != 20 && newVal != 5 * 60 { $0.eyeMode = .custom }
                        }
                    }

                    Divider().opacity(0.45)

                    HStack {
                        Text("完成站立休息后会自动重置眼睛计时，避免站立刚结束立刻补弹眼休。")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                        TactilePillButton(
                            title: "试一下眼休",
                            icon: "play.fill",
                            gradient: AppAccents.eyeGradient,
                            horizontalPadding: 13,
                            verticalPadding: 6.5,
                            fontSize: 12,
                            disabled: !engine.settings.eyeEnabled,
                            action: { engine.beginRest(kind: .eye) }
                        )
                    }
                }
            }
            .padding(24)
        }
        .toggleStyle(.switch)
    }
}

// MARK: - 3. Stand Settings Tab

private struct StandSettingsTab: View {
    @ObservedObject var engine: AppEngine

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SettingsPageHeader(
                    title: "站立提醒",
                    subtitle: "定时打断久坐，按阶段引导肩颈舒展、走动循环与补水恢复。",
                    badge: SettingsIconBadge(symbol: "figure.stand", topColor: AppAccents.standEnd, bottomColor: AppAccents.standStart, size: 32)
                )

                SettingsCard {
                    SettingToggleRow(
                        title: "启用站立活动提醒",
                        isOn: Binding(
                            get: { engine.settings.standEnabled },
                            set: { val in engine.updateSettings { $0.standEnabled = val } }
                        )
                    )

                    Divider().opacity(0.45)

                    DurationEditorRow(
                        label: "站立间隔",
                        seconds: engine.settings.standIntervalSeconds,
                        minSeconds: 10,
                        maxSeconds: 8 * 3600,
                        presets: [
                            ("45 分", 45 * 60),
                            ("1 小时", 60 * 60),
                            ("1.5 小时", 90 * 60),
                            ("2 小时", 120 * 60)
                        ]
                    ) { newVal in
                        engine.updateSettings { $0.standIntervalSeconds = newVal }
                    }

                    Divider().opacity(0.45)

                    DurationEditorRow(
                        label: "每次站立时长",
                        seconds: engine.settings.standDurationSeconds,
                        minSeconds: 10,
                        maxSeconds: 2 * 3600,
                        presets: [
                            ("5 分", 5 * 60),
                            ("10 分", 10 * 60),
                            ("15 分", 15 * 60),
                            ("20 分", 20 * 60)
                        ]
                    ) { newVal in
                        engine.updateSettings { $0.standDurationSeconds = newVal }
                    }
                }

                SettingsCard("动作组合与强度", icon: "figure.walk", iconColors: (AppAccents.standEnd, AppAccents.standStart)) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(StandRoutine.allCases) { routine in
                            let selected = engine.settings.standRoutine == routine
                            Button {
                                engine.updateSettings { $0.standRoutine = routine }
                            } label: {
                                HStack(spacing: 10) {
                                    ZStack {
                                        Circle()
                                            .fill(selected ? AppAccents.standStart.opacity(0.20) : Color.primary.opacity(0.06))
                                        Image(systemName: routineSymbol(routine))
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(selected ? AppAccents.standStart : .secondary)
                                    }
                                    .frame(width: 30, height: 30)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(routine.title)
                                            .font(.system(size: 12.5, weight: .semibold))
                                            .foregroundStyle(.primary)
                                        Text(routine.summary)
                                            .font(.system(size: 11))
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    if selected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(AppAccents.standStart)
                                    }
                                }
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .fill(selected ? AppAccents.standStart.opacity(0.09) : Color.primary.opacity(0.035))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                                .stroke(selected ? AppAccents.standStart.opacity(0.45) : Color.primary.opacity(0.07), lineWidth: 1)
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Divider().opacity(0.45)

                    HStack {
                        Text("活动强度")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Picker("", selection: Binding(
                            get: { engine.settings.standIntensity },
                            set: { val in engine.updateSettings { $0.standIntensity = val } }
                        )) {
                            ForEach(StandIntensity.allCases) { i in
                                Text(i.title).tag(i)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 240)
                    }
                }

                SettingsCard("自定义站立阶段（可选）", icon: "list.bullet.rectangle", iconColors: (Color(red: 0.44, green: 0.62, blue: 0.94), Color(red: 0.28, green: 0.46, blue: 0.86))) {
                    Text("每行一条，格式「标题：动作说明」，最多 8 阶段；留空则使用上面的内置动作组合。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)

                    TextEditor(text: Binding(
                        get: { engine.settings.standCustomStagesText },
                        set: { val in engine.updateSettings { $0.standCustomStagesText = val } }
                    ))
                    .font(.system(size: 12.5, design: .monospaced))
                    .frame(height: 82)
                    .padding(6)
                    .background(
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color(nsColor: .textBackgroundColor))
                            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.primary.opacity(0.12), lineWidth: 1))
                    )

                    HStack {
                        if !engine.settings.standCustomStagesText.isEmpty {
                            Button("清空自定义阶段") {
                                engine.updateSettings { $0.standCustomStagesText = "" }
                            }
                        }
                        Spacer()
                        TactilePillButton(
                            title: "试一下站立",
                            icon: "play.fill",
                            gradient: AppAccents.standGradient,
                            horizontalPadding: 13,
                            verticalPadding: 6.5,
                            fontSize: 12,
                            disabled: !engine.settings.standEnabled,
                            action: { engine.beginRest(kind: .stand) }
                        )
                    }
                }
            }
            .padding(24)
        }
        .toggleStyle(.switch)
    }

    private func routineSymbol(_ routine: StandRoutine) -> String {
        switch routine {
        case .balanced: "figure.stand"
        case .neckShoulder: "arrow.triangle.2.circlepath"
        case .walk: "figure.walk"
        case .reset: "wind"
        }
    }
}

// MARK: - 4. Display & Reminders Tab

private struct DisplaySettingsTab: View {
    @ObservedObject var engine: AppEngine

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SettingsPageHeader(
                    title: "外观与提醒",
                    subtitle: "配置 5 套氛围主题、双屏遮罩、提前预告、空闲检测、眼保健操与打卡提醒。",
                    badge: SettingsIconBadge(
                        symbol: "sparkles",
                        topColor: Color(red: 0.96, green: 0.58, blue: 0.34),
                        bottomColor: Color(red: 0.86, green: 0.36, blue: 0.28),
                        size: 32
                    )
                )

                // Theme picker gallery
                SettingsCard("休息页视觉风格", icon: "paintpalette.fill", iconColors: (Color(red: 0.96, green: 0.52, blue: 0.42), Color(red: 0.82, green: 0.32, blue: 0.56))) {
                    HStack(spacing: 11) {
                        ForEach(RestStyle.allCases) { style in
                            ThemeGalleryCard(style: style, selected: engine.settings.restStyle == style) {
                                engine.updateSettings { $0.restStyle = style }
                            }
                        }
                    }

                    HStack {
                        Text("\(engine.settings.restStyle.title) · \(engine.settings.restStyle.tagline)")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                        Spacer()
                        TactilePillButton(
                            title: "预览当前风格休息页",
                            icon: "eye",
                            gradient: RestThemePalette.palette(for: engine.settings.restStyle).accentGradient,
                            horizontalPadding: 13,
                            verticalPadding: 6,
                            fontSize: 12,
                            action: { engine.beginRest(kind: .eye) }
                        )
                    }
                }

                // Break experience & smart UX protections
                SettingsCard("提醒体验与智能防护", icon: "shield.lefthalf.filled", iconColors: (AppAccents.eyeEnd, AppAccents.eyeStart)) {
                    SettingToggleRow(
                        title: "到点显示全屏休息页",
                        isOn: Binding(
                            get: { engine.settings.showRestWindow },
                            set: { val in engine.updateSettings { $0.showRestWindow = val } }
                        )
                    )

                    SettingToggleRow(
                        title: "双屏 / 多显示器同步遮罩",
                        subtitle: "主屏显示交互卡片，副屏显示匹配主题的氛围倒计时",
                        isOn: Binding(
                            get: { engine.settings.multiMonitorOverlayEnabled },
                            set: { val in engine.updateSettings { $0.multiMonitorOverlayEnabled = val } }
                        ),
                        disabled: !engine.settings.showRestWindow
                    )

                    SettingToggleRow(
                        title: "置顶强提醒",
                        subtitle: "覆盖其他应用；弹出前 2 秒自动开启防误触回车保护",
                        isOn: Binding(
                            get: { engine.settings.restWindowTopmost },
                            set: { val in engine.updateSettings { $0.restWindowTopmost = val } }
                        ),
                        disabled: !engine.settings.showRestWindow
                    )

                    Divider().opacity(0.45)

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("休息前提前预告浮窗")
                                .font(.system(size: 13, weight: .medium))
                            Text("右上角轻浮窗不抢焦点，方便收尾手头输入或推迟")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if engine.settings.preBreakNoticeEnabled {
                            Stepper(
                                "提前 \(engine.settings.preBreakNoticeSeconds) 秒",
                                value: Binding(
                                    get: { engine.settings.preBreakNoticeSeconds },
                                    set: { val in engine.updateSettings { $0.preBreakNoticeSeconds = val } }
                                ),
                                in: 5...60,
                                step: 5
                            )
                            .fixedSize()
                        }
                        Toggle("", isOn: Binding(
                            get: { engine.settings.preBreakNoticeEnabled },
                            set: { val in engine.updateSettings { $0.preBreakNoticeEnabled = val } }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("休息结束播放轻提示音")
                                .font(.system(size: 13, weight: .medium))
                            Text("远眺看远处时不必紧盯屏幕，听声回来即可")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("试听") {
                            engine.playSoundCue(.restComplete, force: true)
                        }
                        .controlSize(.small)
                        Toggle("", isOn: Binding(
                            get: { engine.settings.soundEnabled },
                            set: { val in engine.updateSettings { $0.soundEnabled = val } }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("离座空闲自动暂停并重置计时")
                                .font(.system(size: 13, weight: .medium))
                            Text("无键鼠操作时自动感知，离开工位不空弹提醒")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if engine.settings.idleDetectionEnabled {
                            Stepper(
                                "\(engine.settings.idleThresholdMinutes) 分钟",
                                value: Binding(
                                    get: { engine.settings.idleThresholdMinutes },
                                    set: { val in engine.updateSettings { $0.idleThresholdMinutes = val } }
                                ),
                                in: 1...30
                            )
                            .fixedSize()
                        }
                        Toggle("", isOn: Binding(
                            get: { engine.settings.idleDetectionEnabled },
                            set: { val in engine.updateSettings { $0.idleDetectionEnabled = val } }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }

                    Divider().opacity(0.45)

                    SettingToggleRow(
                        title: "同时发送系统通知",
                        isOn: Binding(
                            get: { engine.settings.notificationsEnabled },
                            set: { val in engine.updateSettings { $0.notificationsEnabled = val } }
                        )
                    )

                    HStack {
                        Text("菜单栏显示方式")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Picker("", selection: Binding(
                            get: { engine.settings.menuBarMode },
                            set: { val in engine.updateSettings { $0.menuBarMode = val } }
                        )) {
                            ForEach(MenuBarMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .frame(width: 190)
                    }

                    HStack(spacing: 10) {
                        Text("菜单栏图标风格")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        HStack(spacing: 7) {
                            ForEach(MenuBarIconStyle.allCases) { style in
                                let selected = engine.settings.menuBarIconStyle == style
                                Button {
                                    engine.updateSettings { $0.menuBarIconStyle = style }
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(nsImage: MenuBarIconRenderer.previewImage(style: style))
                                            .renderingMode(.template)
                                            .resizable()
                                            .frame(width: 15, height: 15)
                                        Text(style.title)
                                            .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(selected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .strokeBorder(selected ? Color.accentColor.opacity(0.42) : Color.clear, lineWidth: 1)
                                            )
                                    )
                                    .foregroundStyle(selected ? Color.accentColor : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    SettingToggleRow(
                        title: "登录 macOS 时自动启动",
                        isOn: Binding(
                            get: { engine.settings.launchAtLogin },
                            set: { val in engine.updateSettings { $0.launchAtLogin = val } }
                        )
                    )

                    if let err = engine.launchAtLoginError {
                        Text(err)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.orange)
                    }
                }

                // Eye exercise scheduled reminder (default 11:00 & 16:00)
                SettingsCard("眼保健操提醒", icon: "hand.raised.fingers.spread", iconColors: (AppAccents.standEnd, AppAccents.eyeStart)) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("每天定时提醒做眼保健操")
                                .font(.system(size: 13, weight: .medium))
                            Text("四节穴位引导（攒竹·睛明·四白·太阳穴），切节与结束自动播放轻提示音")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("立即体验") {
                            engine.beginRest(kind: .eyeExercise)
                        }
                        .controlSize(.small)

                        Toggle("", isOn: Binding(
                            get: { engine.settings.eyeExerciseEnabled },
                            set: { val in engine.updateSettings { $0.eyeExerciseEnabled = val } }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }

                    Divider().opacity(0.45)

                    HStack(alignment: .center, spacing: 8) {
                        Text("提醒时间")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(.secondary)

                        ForEach(Array(engine.settings.eyeExerciseTimes.enumerated()), id: \.offset) { index, minute in
                            HStack(spacing: 4) {
                                DatePicker(
                                    "",
                                    selection: Binding(
                                        get: { TimeFormatting.dateFromMinuteOfDay(minute) },
                                        set: { newDate in
                                            let m = TimeFormatting.currentMinuteOfDay(for: newDate)
                                            engine.updateSettings { s in
                                                guard s.eyeExerciseTimes.indices.contains(index) else { return }
                                                s.eyeExerciseTimes[index] = m
                                            }
                                        }
                                    ),
                                    displayedComponents: .hourAndMinute
                                )
                                .labelsHidden()
                                .disabled(!engine.settings.eyeExerciseEnabled)

                                if engine.settings.eyeExerciseTimes.count > 1 {
                                    Button {
                                        engine.updateSettings { s in
                                            guard s.eyeExerciseTimes.indices.contains(index) else { return }
                                            s.eyeExerciseTimes.remove(at: index)
                                        }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 12))
                                            .foregroundStyle(.tertiary)
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(!engine.settings.eyeExerciseEnabled)
                                }
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.primary.opacity(0.045))
                            )
                        }

                        if engine.settings.eyeExerciseTimes.count < 6 {
                            Button {
                                engine.updateSettings { s in
                                    let candidates = [11 * 60, 16 * 60, 20 * 60, 10 * 60, 15 * 60, 18 * 60]
                                    let next = candidates.first(where: { !s.eyeExerciseTimes.contains($0) }) ?? (19 * 60)
                                    s.eyeExerciseTimes.append(next)
                                }
                            } label: {
                                Label("添加", systemImage: "plus")
                                    .font(.system(size: 11.5, weight: .medium))
                            }
                            .controlSize(.small)
                            .disabled(!engine.settings.eyeExerciseEnabled)
                        }

                        Spacer()
                    }

                    HStack(spacing: 8) {
                        Text("单次时长")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(.secondary)

                        ForEach([2, 3, 4, 5], id: \.self) { mins in
                            let selected = engine.settings.eyeExerciseDurationSeconds == mins * 60
                            Button {
                                engine.updateSettings { $0.eyeExerciseDurationSeconds = mins * 60 }
                            } label: {
                                Text("\(mins) 分钟")
                                    .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(
                                        Capsule()
                                            .fill(selected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05))
                                    )
                                    .foregroundStyle(selected ? Color.accentColor : .secondary)
                            }
                            .buttonStyle(.plain)
                            .disabled(!engine.settings.eyeExerciseEnabled)
                        }

                        Spacer()
                    }
                }

                // Checkin reminder
                SettingsCard("打卡强提醒", icon: "alarm.fill", iconColors: (AppAccents.checkinEnd, AppAccents.checkinStart)) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(engine.settings.checkinWeekdaysOnly ? "工作日到点全屏提醒打卡" : "每天到点全屏提醒打卡")
                                .font(.system(size: 13, weight: .medium))
                            Text(engine.settings.checkinWeekdaysOnly ? "周一至周五提醒（周六、周日不打扰），开会或全屏投屏时照弹，错过不再补弹" : "开会或全屏投屏时也照弹，错过当天不再补弹")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        DatePicker(
                            "",
                            selection: Binding(
                                get: { TimeFormatting.dateFromMinuteOfDay(engine.settings.checkinMinute) },
                                set: { d in engine.updateSettings { $0.checkinMinute = TimeFormatting.currentMinuteOfDay(for: d) } }
                            ),
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                        .disabled(!engine.settings.checkinEnabled)

                        Button("预览全屏") {
                            engine.presentCheckinOverlay(markToday: false)
                        }
                        .controlSize(.small)

                        Toggle("", isOn: Binding(
                            get: { engine.settings.checkinEnabled },
                            set: { val in engine.updateSettings { $0.checkinEnabled = val } }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }

                    Divider().opacity(0.45)

                    SettingToggleRow(
                        title: "周六、周日免提醒",
                        subtitle: "周末自动跳过晨间打卡弹窗",
                        isOn: Binding(
                            get: { engine.settings.checkinWeekdaysOnly },
                            set: { val in engine.updateSettings { $0.checkinWeekdaysOnly = val } }
                        ),
                        disabled: !engine.settings.checkinEnabled
                    )
                }
            }
            .padding(24)
        }
        .toggleStyle(.switch)
    }
}

private struct ThemeGalleryCard: View {
    let style: RestStyle
    let selected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        let p = RestThemePalette.palette(for: style)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 7) {
                ZStack {
                    LinearGradient(
                        colors: [p.backdropTop, p.backdropMid, p.backdropBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    RadialGradient(
                        colors: [p.orbPrimary.opacity(0.45), .clear],
                        center: .topLeading,
                        startRadius: 2,
                        endRadius: 68
                    )
                    RadialGradient(
                        colors: [p.orbWarm.opacity(0.38), .clear],
                        center: .bottomTrailing,
                        startRadius: 2,
                        endRadius: 58
                    )

                    ZStack {
                        Circle()
                            .stroke(p.primaryText.opacity(0.14), lineWidth: 2.5)
                        Circle()
                            .trim(from: 0, to: 0.72)
                            .stroke(p.accentGradient, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("20")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(p.primaryText)
                    }
                    .frame(width: 34, height: 34)

                    if selected {
                        VStack {
                            HStack {
                                Spacer()
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 13))
                                    .foregroundStyle(.white, Color.accentColor)
                                    .padding(5)
                            }
                            Spacer()
                        }
                    }
                }
                .frame(height: 66)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(
                            selected ? Color.accentColor : Color.primary.opacity(isHovering ? 0.20 : 0.10),
                            lineWidth: selected ? 2.2 : 1
                        )
                )
                .shadow(color: selected ? Color.accentColor.opacity(0.22) : .clear, radius: 6, x: 0, y: 2)

                Text(style.title)
                    .font(.system(size: 12, weight: selected ? .semibold : .medium))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .scaleEffect(isHovering ? 1.02 : 1.0)
            .animation(.easeOut(duration: 0.14), value: isHovering)
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}
