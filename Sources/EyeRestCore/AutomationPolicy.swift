import Foundation

public enum AutomationDecision: Equatable, Sendable {
    case normal
    case lightDistraction(reason: String, badge: String)
    case autoPause(reason: String, badge: String)

    public var isLightDistraction: Bool {
        if case .lightDistraction = self { return true }
        return false
    }

    public var isAutoPause: Bool {
        if case .autoPause = self { return true }
        return false
    }

    public var actionTitle: String {
        switch self {
        case .normal: "正常提醒"
        case .lightDistraction: "只发通知"
        case .autoPause: "自动暂停"
        }
    }

    public var reason: String {
        switch self {
        case .normal: "无限制条件命中"
        case .lightDistraction(let reason, _): reason
        case .autoPause(let reason, _): reason
        }
    }

    public var badge: String? {
        switch self {
        case .normal: nil
        case .lightDistraction(_, let badge): badge
        case .autoPause(_, let badge): badge
        }
    }
}

public struct AutomationContext: Equatable, Sendable {
    public var frontmostAppName: String?
    public var frontmostBundleID: String?
    public var manualFocusMode: Bool
    public var presentationModeActive: Bool
    public var calendarEventTitle: String?
    public var calendarEventSearchText: String?
    public var currentMinuteOfDay: Int

    public init(
        frontmostAppName: String? = nil,
        frontmostBundleID: String? = nil,
        manualFocusMode: Bool = false,
        presentationModeActive: Bool = false,
        calendarEventTitle: String? = nil,
        calendarEventSearchText: String? = nil,
        currentMinuteOfDay: Int = TimeFormatting.currentMinuteOfDay()
    ) {
        self.frontmostAppName = frontmostAppName
        self.frontmostBundleID = frontmostBundleID
        self.manualFocusMode = manualFocusMode
        self.presentationModeActive = presentationModeActive
        self.calendarEventTitle = calendarEventTitle
        self.calendarEventSearchText = calendarEventSearchText
        self.currentMinuteOfDay = currentMinuteOfDay
    }
}

public enum AutomationPolicyEvaluator {
    public static func isQuietHoursActive(enabled: Bool, startMinute: Int, endMinute: Int, currentMinute: Int) -> Bool {
        guard enabled else { return false }
        let start = TimeFormatting.sanitizeMinuteOfDay(startMinute)
        let end = TimeFormatting.sanitizeMinuteOfDay(endMinute)
        let now = TimeFormatting.sanitizeMinuteOfDay(currentMinute)
        guard start != end else { return false }
        if start < end {
            return now >= start && now < end
        }
        return now >= start || now < end
    }

    public static func matchesApplication(bundleID: String?, appName: String?, tokens: [String]) -> Bool {
        guard !tokens.isEmpty else { return false }
        let haystacks = [bundleID?.lowercased(), appName?.lowercased()].compactMap { $0 }.filter { !$0.isEmpty }
        guard !haystacks.isEmpty else { return false }
        for token in tokens {
            let needle = token.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !needle.isEmpty else { continue }
            if haystacks.contains(where: { $0.contains(needle) }) {
                return true
            }
        }
        return false
    }

    public static func matchesText(_ text: String?, tokens: [String]) -> Bool {
        guard let raw = text?.lowercased(), !raw.isEmpty, !tokens.isEmpty else { return false }
        return tokens.contains { token in
            let needle = token.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return !needle.isEmpty && raw.contains(needle)
        }
    }

    /// Priority: manualFocus (for light distraction) vs auto policy: Ignore > AutoPause > QuietHours / Presentation / Calendar / FocusApp
    public static func evaluate(settings: EyeRestSettings, context: AutomationContext) -> AutomationDecision {
        let appLabel = context.frontmostAppName?.isEmpty == false ? context.frontmostAppName! : "前台应用"

        if settings.autoFocusModeEnabled {
            // 1. Ignore list wins over all automated rules
            if matchesApplication(bundleID: context.frontmostBundleID, appName: context.frontmostAppName, tokens: settings.ignoreAppTokens) {
                if context.manualFocusMode {
                    return .lightDistraction(reason: "手动轻打扰已开启", badge: "工作")
                }
                return .normal
            }

            // 2. Auto-pause: app or calendar keyword
            if matchesApplication(bundleID: context.frontmostBundleID, appName: context.frontmostAppName, tokens: settings.autoPauseAppTokens) {
                return .autoPause(reason: "自动暂停应用：\(appLabel)", badge: "自动暂停")
            }

            if settings.calendarFocusModeEnabled, let eventTitle = context.calendarEventTitle {
                let searchText = context.calendarEventSearchText ?? eventTitle
                if matchesText(searchText, tokens: settings.calendarAutoPauseTokens) {
                    return .autoPause(reason: "日程暂停：\(eventTitle)", badge: "日程暂停")
                }
            }
        }

        // 3. Manual light-distraction
        if context.manualFocusMode {
            return .lightDistraction(reason: "手动轻打扰已开启", badge: "工作")
        }

        guard settings.autoFocusModeEnabled else {
            return .normal
        }

        // 4. Presentation / Fullscreen
        if settings.presentationFocusModeEnabled && context.presentationModeActive {
            return .lightDistraction(reason: "检测到全屏/演示状态", badge: "演示")
        }

        // 5. Quiet hours
        if isQuietHoursActive(
            enabled: settings.quietHoursEnabled,
            startMinute: settings.quietHoursStartMinute,
            endMinute: settings.quietHoursEndMinute,
            currentMinute: context.currentMinuteOfDay
        ) {
            let range = "\(TimeFormatting.formatMinuteOfDay(settings.quietHoursStartMinute))–\(TimeFormatting.formatMinuteOfDay(settings.quietHoursEndMinute))"
            return .lightDistraction(reason: "安静时段：\(range)", badge: "安静")
        }

        // 6. Calendar focus
        if settings.calendarFocusModeEnabled, let eventTitle = context.calendarEventTitle {
            return .lightDistraction(reason: "日历会议：\(eventTitle)", badge: "会议")
        }

        // 7. Focus app tokens
        if matchesApplication(bundleID: context.frontmostBundleID, appName: context.frontmostAppName, tokens: settings.focusAppTokens) {
            return .lightDistraction(reason: "轻打扰应用：\(appLabel)", badge: "轻打扰")
        }

        return .normal
    }
}

public enum AutomationRoute: Equatable, Sendable {
    case openSettings(tab: String?)
    case focus(mode: FocusToggle)
    case pause(seconds: TimeInterval)
    case pauseToday
    case resume
    case startRest(ReminderKind)
    case quickProfile(String)
    case quickRhythm(String)
    case checkinPreview
    case emergencyClose
    case importBackup
    case copyDiagnostics

    public enum FocusToggle: Equatable, Sendable {
        case on, off, toggle
    }

    case pauseIndefinitely
    case pauseToggle

    public static func parse(_ url: URL) -> AutomationRoute? {
        guard url.scheme?.lowercased() == Brand.urlScheme else { return nil }
        var parts: [String] = []
        if let host = url.host, !host.isEmpty {
            parts.append(host.lowercased())
        }
        let pathParts = url.pathComponents
            .filter { $0 != "/" && !$0.isEmpty }
            .map { $0.lowercased() }
        parts.append(contentsOf: pathParts)

        let command = parts.first ?? "settings"
        let arg = parts.count > 1 ? parts[1] : ""

        switch command {
        case "settings", "open-settings":
            return .openSettings(tab: arg.isEmpty ? nil : arg)
        case "focus", "work", "quiet":
            if ["off", "false", "0", "disable"].contains(arg) {
                return .focus(mode: .off)
            } else if arg == "toggle" {
                return .focus(mode: .toggle)
            }
            return .focus(mode: .on)
        case "pause":
            if arg.isEmpty || arg == "on" || arg == "all" || arg == "forever" {
                return .pauseIndefinitely
            }
            if arg == "toggle" { return .pauseToggle }
            if arg == "today" { return .pauseToday }
            if arg == "off" || arg == "resume" { return .resume }
            guard let seconds = parseDurationToken(arg), seconds > 0 else { return nil }
            return .pause(seconds: seconds)
        case "resume":
            return .resume
        case "rest":
            if arg == "eye" { return .startRest(.eye) }
            if arg == "stand" { return .startRest(.stand) }
            if arg == "exercise" || arg == "eye-exercise" { return .startRest(.eyeExercise) }
            return nil
        case "exercise", "eye-exercise":
            return .startRest(.eyeExercise)
        case "setup", "quick-setup":
            return .quickProfile(arg.isEmpty ? "balanced" : arg)
        case "rhythm", "preset":
            guard !arg.isEmpty else { return nil }
            return .quickRhythm(arg)
        case "checkin":
            return .checkinPreview
        case "emergency":
            return .emergencyClose
        case "backup":
            if arg == "import" || arg == "restore" { return .importBackup }
            return nil
        case "diagnostics", "diagnostic":
            return .copyDiagnostics
        default:
            return nil
        }
    }

    public static func parseDurationToken(_ token: String) -> TimeInterval? {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return nil }
        if trimmed.hasSuffix("h"), let v = Double(trimmed.dropLast()), v > 0 {
            return v * 3600
        }
        if trimmed.hasSuffix("m"), let v = Double(trimmed.dropLast()), v > 0 {
            return v * 60
        }
        if trimmed.hasSuffix("s"), let v = Double(trimmed.dropLast()), v > 0 {
            return v
        }
        if let v = Double(trimmed), v > 0 {
            return v * 60
        }
        return nil
    }
}
