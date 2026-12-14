import AppKit
import EyeRestCore
import SwiftUI
import UniformTypeIdentifiers

// MARK: - 5. Automation Tab

struct AutomationSettingsTab: View {
    @ObservedObject var engine: AppEngine
    let onEditKeywords: () -> Void
    @State private var copiedURL: String?

    private let quickURLs: [(title: String, url: String)] = [
        ("开启轻打扰", "songyixia://focus/on"),
        ("关闭轻打扰", "songyixia://focus/off"),
        ("切换轻打扰", "songyixia://focus/toggle"),
        ("暂停所有计时", "songyixia://pause"),
        ("暂停 30 分钟", "songyixia://pause/30m"),
        ("继续计时", "songyixia://resume"),
        ("立即眼休", "songyixia://rest/eye"),
        ("立即站立", "songyixia://rest/stand"),
        ("开始眼保健操", "songyixia://exercise"),
        ("打开设置", "songyixia://settings")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SettingsPageHeader(
                    title: "智能免打扰",
                    subtitle: "开会、演示、看视频或安静时段自动降打扰或暂停计时，优先级：忽略 > 自动暂停 > 只发通知。",
                    badge: SettingsIconBadge(
                        symbol: "wand.and.stars",
                        topColor: Color(red: 0.58, green: 0.44, blue: 0.96),
                        bottomColor: Color(red: 0.40, green: 0.32, blue: 0.86),
                        size: 32
                    )
                )

                SettingsCard("当前实时策略", icon: "waveform.path.ecg", iconColors: (AppAccents.focusStart, AppAccents.focusEnd)) {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(decisionColor.opacity(0.18))
                            Circle().fill(decisionColor).frame(width: 9, height: 9)
                        }
                        .frame(width: 24, height: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("最终动作：\(engine.automationDecision.actionTitle)")
                                .font(.system(size: 14, weight: .semibold))
                            Text(engine.automationDecision.reason)
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let extApp = engine.lastExternalAppName {
                            Text("最近前台：\(extApp)")
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4.5)
                                .background(Capsule().fill(Color.primary.opacity(0.06)))
                        }
                    }

                    if let lastText = engine.lastAutomationActionText {
                        Divider().opacity(0.4)
                        HStack {
                            Text("最近动作：\(engine.lastAutomationActionAt.map { TimeFormatting.formatClockTime($0) + " · " } ?? "")\(lastText)")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                    }
                }

                SettingsCard("自动场景规则", icon: "slider.horizontal.3", iconColors: (AppAccents.eyeEnd, AppAccents.eyeStart)) {
                    SettingToggleRow(
                        title: "启用自动轻打扰与自动暂停",
                        isOn: Binding(
                            get: { engine.settings.autoFocusModeEnabled },
                            set: { val in engine.updateSettings { $0.autoFocusModeEnabled = val } }
                        )
                    )

                    Divider().opacity(0.45)

                    SettingToggleRow(
                        title: "全屏应用 / 演示投屏时自动只发通知",
                        isOn: Binding(
                            get: { engine.settings.presentationFocusModeEnabled },
                            set: { val in engine.updateSettings { $0.presentationFocusModeEnabled = val } }
                        ),
                        disabled: !engine.settings.autoFocusModeEnabled
                    )

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("日历会议联动")
                                .font(.system(size: 13, weight: .medium))
                            Text("日历授权：\(engine.calendarMonitor.statusText) · 会议中只发通知或按关键词暂停")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if !engine.calendarMonitor.isAuthorized && engine.settings.calendarFocusModeEnabled {
                            Button("请求授权") {
                                engine.calendarMonitor.requestAccessIfNeeded { _ in
                                    engine.refreshAutomationState(forceCalendar: true)
                                }
                            }
                            .controlSize(.small)
                        }
                        Toggle("", isOn: Binding(
                            get: { engine.settings.calendarFocusModeEnabled },
                            set: { val in engine.updateSettings { $0.calendarFocusModeEnabled = val } }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .disabled(!engine.settings.autoFocusModeEnabled)
                    }

                    Divider().opacity(0.45)

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("固定安静时段")
                                .font(.system(size: 13, weight: .medium))
                            Text("设定时段内只发通知，不弹全屏休息页")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        DatePicker(
                            "",
                            selection: Binding(
                                get: { TimeFormatting.dateFromMinuteOfDay(engine.settings.quietHoursStartMinute) },
                                set: { d in engine.updateSettings { $0.quietHoursStartMinute = TimeFormatting.currentMinuteOfDay(for: d) } }
                            ),
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                        .disabled(!engine.settings.quietHoursEnabled || !engine.settings.autoFocusModeEnabled)

                        Text("至")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)

                        DatePicker(
                            "",
                            selection: Binding(
                                get: { TimeFormatting.dateFromMinuteOfDay(engine.settings.quietHoursEndMinute) },
                                set: { d in engine.updateSettings { $0.quietHoursEndMinute = TimeFormatting.currentMinuteOfDay(for: d) } }
                            ),
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                        .disabled(!engine.settings.quietHoursEnabled || !engine.settings.autoFocusModeEnabled)

                        Toggle("", isOn: Binding(
                            get: { engine.settings.quietHoursEnabled },
                            set: { val in engine.updateSettings { $0.quietHoursEnabled = val } }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .disabled(!engine.settings.autoFocusModeEnabled)
                    }

                    Divider().opacity(0.45)

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("应用与日程策略关键词")
                                .font(.system(size: 13, weight: .medium))
                            Text("应用：轻打扰 \(engine.settings.focusAppTokens.count) · 暂停 \(engine.settings.autoPauseAppTokens.count) · 忽略 \(engine.settings.ignoreAppTokens.count)  |  日程：轻打扰 \(engine.settings.calendarFocusTokens.count) · 暂停 \(engine.settings.calendarAutoPauseTokens.count)")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("编辑关键词…", action: onEditKeywords)
                    }
                }

                SettingsCard("外部自动化链接（快捷指令 / Raycast / Hammerspoon）", icon: "link", iconColors: (Color(red: 0.36, green: 0.62, blue: 0.96), Color(red: 0.22, green: 0.44, blue: 0.88))) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 172), spacing: 8)], spacing: 8) {
                        ForEach(quickURLs, id: \.url) { item in
                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(item.url, forType: .string)
                                copiedURL = item.url
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.title)
                                            .font(.system(size: 12, weight: .medium))
                                            .foregroundStyle(.primary)
                                        Text(item.url)
                                            .font(.system(size: 10.5, design: .monospaced))
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Image(systemName: copiedURL == item.url ? "checkmark.circle.fill" : "doc.on.doc")
                                        .font(.system(size: 11.5))
                                        .foregroundStyle(copiedURL == item.url ? .green : .secondary)
                                }
                                .padding(.horizontal, 11)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(Color.primary.opacity(0.04))
                                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(Color.primary.opacity(0.06), lineWidth: 0.8))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(24)
        }
        .toggleStyle(.switch)
    }

    private var decisionColor: Color {
        switch engine.automationDecision {
        case .normal: .green
        case .lightDistraction: .indigo
        case .autoPause: .orange
        }
    }
}

// MARK: - Keyword Editor Sheet

struct AutomationKeywordEditorSheet: View {
    @ObservedObject var engine: AppEngine
    @Environment(\.dismiss) private var dismiss

    @State private var focusAppsText: String = ""
    @State private var autoPauseAppsText: String = ""
    @State private var ignoreAppsText: String = ""
    @State private var calFocusText: String = ""
    @State private var calPauseText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("编辑自动化策略关键词")
                        .font(.system(size: 16, weight: .semibold))
                    Text("优先级：应用忽略 > 应用/日程自动暂停 > 只发通知（用逗号或换行分隔）")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("恢复默认") {
                    focusAppsText = DefaultAutomationTokens.focusApps.joined(separator: ", ")
                    autoPauseAppsText = DefaultAutomationTokens.autoPauseApps.joined(separator: ", ")
                    ignoreAppsText = ""
                    calFocusText = DefaultAutomationTokens.calendarFocus.joined(separator: ", ")
                    calPauseText = DefaultAutomationTokens.calendarAutoPause.joined(separator: ", ")
                }
            }

            if let extToken = engine.lastExternalBundleID ?? engine.lastExternalAppName {
                HStack(spacing: 8) {
                    Text("最近前台应用：\(engine.lastExternalAppName ?? extToken)")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("加入轻打扰") { focusAppsText = appendToken(extToken, to: focusAppsText) }
                    Button("加入暂停") { autoPauseAppsText = appendToken(extToken, to: autoPauseAppsText) }
                    Button("加入忽略") { ignoreAppsText = appendToken(extToken, to: ignoreAppsText) }
                }
                .controlSize(.small)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.04)))
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    tokenEditor(title: "应用只发通知（会议、PPT 等）", text: $focusAppsText)
                    tokenEditor(title: "应用自动暂停（视频、游戏等）", text: $autoPauseAppsText)
                    tokenEditor(title: "应用忽略（不触发任何自动策略）", text: $ignoreAppsText)
                    tokenEditor(title: "日程只发通知关键词", text: $calFocusText)
                    tokenEditor(title: "日程自动暂停关键词（面试、录屏、答辩等）", text: $calPauseText)
                }
            }

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("保存") {
                    engine.updateSettings { s in
                        s.focusAppTokens = DefaultAutomationTokens.parseCSVOrLines(focusAppsText)
                        s.autoPauseAppTokens = DefaultAutomationTokens.parseCSVOrLines(autoPauseAppsText)
                        s.ignoreAppTokens = DefaultAutomationTokens.parseCSVOrLines(ignoreAppsText)
                        s.calendarFocusTokens = DefaultAutomationTokens.parseCSVOrLines(calFocusText)
                        s.calendarAutoPauseTokens = DefaultAutomationTokens.parseCSVOrLines(calPauseText)
                    }
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 580, height: 520)
        .onAppear {
            focusAppsText = engine.settings.focusAppTokens.joined(separator: ", ")
            autoPauseAppsText = engine.settings.autoPauseAppTokens.joined(separator: ", ")
            ignoreAppsText = engine.settings.ignoreAppTokens.joined(separator: ", ")
            calFocusText = engine.settings.calendarFocusTokens.joined(separator: ", ")
            calPauseText = engine.settings.calendarAutoPauseTokens.joined(separator: ", ")
        }
    }

    private func tokenEditor(title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
            TextEditor(text: text)
                .font(.system(size: 12, design: .monospaced))
                .frame(height: 54)
                .padding(5)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(nsColor: .textBackgroundColor))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.12), lineWidth: 1))
                )
        }
    }

    private func appendToken(_ token: String, to existing: String) -> String {
        let merged = DefaultAutomationTokens.append([token], to: DefaultAutomationTokens.parseCSVOrLines(existing))
        return merged.joined(separator: ", ")
    }
}

// MARK: - 6. Stats Tab

struct StatsSettingsTab: View {
    @ObservedObject var engine: AppEngine
    @State private var hoveredDay: DailyStats?
    @State private var hoveredBarDay: DailyStats?
    @State private var statusBanner: String?

    private var last7Days: [DailyStats] {
        Array(engine.recentHistory.suffix(7))
    }

    private var total30Eye: Int { engine.recentHistory.reduce(0) { $0 + $1.eyeDone } }
    private var total30Stand: Int { engine.recentHistory.reduce(0) { $0 + $1.standDone } }
    private var total30StandSeconds: Int { engine.recentHistory.reduce(0) { $0 + $1.standSeconds } }
    private var total30Skipped: Int { engine.recentHistory.reduce(0) { $0 + $1.skipped } }

    private var skipRateText: String {
        let denom = total30Eye + total30Stand + total30Skipped
        guard denom > 0 else { return "0%" }
        return "\(Int((Double(total30Skipped) * 100.0 / Double(denom)).rounded()))%"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SettingsPageHeader(
                    title: "休息统计",
                    subtitle: "本地记录近 30 天的护眼、站立和免打扰数据，支持 CSV 导出与 JSON 备份恢复。",
                    badge: SettingsIconBadge(
                        symbol: "chart.bar",
                        topColor: Color(red: 0.22, green: 0.72, blue: 0.74),
                        bottomColor: Color(red: 0.12, green: 0.52, blue: 0.62),
                        size: 32
                    )
                )

                // Summary KPI cards
                HStack(spacing: 12) {
                    kpiCard(icon: "eye.fill", colors: (AppAccents.eyeEnd, AppAccents.eyeStart), title: "今日护眼", value: "\(engine.todayStats.eyeDone)", sub: "近 30 天 \(total30Eye)")
                    kpiCard(icon: "figure.stand", colors: (AppAccents.standEnd, AppAccents.standStart), title: "今日站立", value: "\(engine.todayStats.standDone)", sub: "近 30 天 \(total30Stand)")
                    kpiCard(icon: "clock.fill", colors: (Color(red: 0.98, green: 0.72, blue: 0.34), Color(red: 0.90, green: 0.48, blue: 0.22)), title: "累计站立", value: TimeFormatting.formatHumanMinutes(total30StandSeconds), sub: "今日 \(TimeFormatting.formatHumanMinutes(engine.todayStats.standSeconds))")
                    kpiCard(icon: "flame.fill", colors: (Color(red: 0.98, green: 0.52, blue: 0.34), Color(red: 0.86, green: 0.28, blue: 0.32)), title: "连续达标", value: "\(engine.streakDays) 天", sub: "30 天跳过率 \(skipRateText)")
                }

                // 7-day stacked gradient bar chart
                SettingsCard("近 7 天趋势", icon: "chart.bar.xaxis", iconColors: (AppAccents.eyeEnd, AppAccents.eyeStart)) {
                    let maxTotal = max(1, last7Days.map(\.totalDone).max() ?? 1)
                    HStack(alignment: .bottom, spacing: 14) {
                        ForEach(last7Days, id: \.dateKey) { day in
                            let isHovered = hoveredBarDay?.dateKey == day.dateKey
                            VStack(spacing: 6) {
                                Text("\(day.totalDone)")
                                    .font(.system(size: 11, weight: isHovered ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(isHovered ? .primary : .secondary)
                                    .monospacedDigit()

                                GeometryReader { geo in
                                    let eyeH = geo.size.height * CGFloat(day.eyeDone) / CGFloat(maxTotal)
                                    let standH = geo.size.height * CGFloat(day.standDone) / CGFloat(maxTotal)
                                    VStack(spacing: 2.5) {
                                        Spacer(minLength: 0)
                                        if day.standDone > 0 {
                                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                .fill(AppAccents.standGradient)
                                                .frame(height: max(5, standH))
                                        }
                                        if day.eyeDone > 0 {
                                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                .fill(AppAccents.eyeGradient)
                                                .frame(height: max(5, eyeH))
                                        }
                                        if day.totalDone == 0 {
                                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                                .fill(Color.primary.opacity(0.08))
                                                .frame(height: 5)
                                        }
                                    }
                                    .frame(maxWidth: 32)
                                    .frame(maxWidth: .infinity)
                                }
                                .frame(height: 112)

                                Text(String(day.dateKey.suffix(5)))
                                    .font(.system(size: 10.5, weight: isHovered ? .semibold : .regular))
                                    .foregroundStyle(isHovered ? .primary : .secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(isHovered ? Color.primary.opacity(0.04) : .clear)
                            )
                            .onHover { inside in
                                hoveredBarDay = inside ? day : (hoveredBarDay?.dateKey == day.dateKey ? nil : hoveredBarDay)
                            }
                        }
                    }

                    HStack(spacing: 16) {
                        legendDot(gradient: AppAccents.eyeGradient, label: "眼睛休息")
                        legendDot(gradient: AppAccents.standGradient, label: "站立活动")
                        Spacer()
                        if let day = hoveredBarDay {
                            Text("\(day.dateKey)：护眼 \(day.eyeDone) · 站立 \(day.standDone) · 跳过 \(day.skipped)")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                // 30-day interactive heatmap
                SettingsCard("近 30 天热力图", icon: "calendar", iconColors: (AppAccents.standEnd, AppAccents.standStart)) {
                    let maxCount = max(1, engine.recentHistory.map(\.totalDone).max() ?? 1)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 10), spacing: 6) {
                        ForEach(engine.recentHistory, id: \.dateKey) { day in
                            let ratio = Double(day.totalDone) / Double(maxCount)
                            let isHovered = hoveredDay?.dateKey == day.dateKey
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(heatColor(for: day.totalDone, ratio: ratio))
                                .frame(height: 26)
                                .overlay(
                                    Text(String(day.dateKey.suffix(2)))
                                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                                        .foregroundStyle(ratio > 0.42 ? Color.white : Color.secondary)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .stroke(isHovered ? Color.primary.opacity(0.55) : .clear, lineWidth: 1.4)
                                )
                                .onHover { inside in
                                    hoveredDay = inside ? day : (hoveredDay?.dateKey == day.dateKey ? nil : hoveredDay)
                                }
                        }
                    }

                    if let day = hoveredDay {
                        Text("\(day.dateKey)：护眼 \(day.eyeDone) 次 · 站立 \(day.standDone) 次（\(TimeFormatting.formatHumanMinutes(day.standSeconds))）· 跳过 \(day.skipped) 次")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(.secondary)
                    } else {
                        Text("悬停任意日期格可查看当天明细。")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                }

                // Backup / Export / Diagnostics
                SettingsCard("数据备份与诊断", icon: "externaldrive.fill", iconColors: (Color(red: 0.46, green: 0.52, blue: 0.62), Color(red: 0.30, green: 0.36, blue: 0.46))) {
                    HStack(spacing: 10) {
                        Button("导出 CSV…") { exportCSV() }
                        Button("备份 JSON…") { exportBackupJSON() }
                        Button("恢复 JSON…") { importBackupJSON() }
                        Spacer()
                        Button("复制精简诊断") {
                            engine.copyDiagnosticsToPasteboard()
                            statusBanner = "已复制诊断信息到剪贴板"
                        }
                    }

                    if let banner = statusBanner {
                        Text(banner)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(24)
        }
    }

    private func kpiCard(icon: String, colors: (Color, Color), title: String, value: String, sub: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SettingsIconBadge(symbol: icon, topColor: colors.0, bottomColor: colors.1, size: 22)
                Text(title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
            Text(sub)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(14)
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

    private func legendDot(gradient: LinearGradient, label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(gradient).frame(width: 8.5, height: 8.5)
            Text(label).font(.system(size: 11.5)).foregroundStyle(.secondary)
        }
    }

    private func heatColor(for count: Int, ratio: Double) -> Color {
        guard count > 0 else { return Color.primary.opacity(0.055) }
        return Color(red: 0.08, green: 0.58, blue: 0.66).opacity(0.20 + 0.76 * ratio)
    }

    private func exportCSV() {
        let panel = NSSavePanel()
        panel.title = "导出休息统计"
        panel.nameFieldStringValue = "songyixia-stats-\(TimeFormatting.todayKey()).csv"
        panel.allowedContentTypes = [.commaSeparatedText]
        if panel.runModal() == .OK, let url = panel.url {
            let csv = engine.statsStore.exportCSV()
            try? csv.write(to: url, atomically: true, encoding: .utf8)
            statusBanner = "已导出 CSV：\(url.lastPathComponent)"
        }
    }

    private func exportBackupJSON() {
        let panel = NSSavePanel()
        panel.title = "备份设置与统计数据"
        panel.nameFieldStringValue = "songyixia-backup-\(TimeFormatting.todayKey()).json"
        panel.allowedContentTypes = [.json]
        if panel.runModal() == .OK, let url = panel.url,
           let data = engine.statsStore.exportBackupJSON(settings: engine.settings) {
            try? data.write(to: url, options: .atomic)
            statusBanner = "已导出备份：\(url.lastPathComponent)"
        }
    }

    private func importBackupJSON() {
        let panel = NSOpenPanel()
        panel.title = "恢复备份 JSON"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.json]
        if panel.runModal() == .OK, let url = panel.url, let data = try? Data(contentsOf: url) {
            var updated = engine.settings
            let result = engine.statsStore.importBackupJSON(data, into: &updated)
            if result.restoredSettings {
                engine.updateSettings(resetTimers: true) { $0 = updated }
            }
            engine.refreshPublishedStats()
            statusBanner = "已恢复：设置 \(result.restoredSettings ? "✓" : "–") · \(result.restoredDays) 天统计"
        }
    }
}
