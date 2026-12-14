import Foundation

public enum SettingsKeys {
    public static let eyeEnabled = "eyeEnabled"
    public static let eyeMode = "eyeMode"
    public static let eyeFocusSeconds = "eyeFocusSeconds"
    public static let eyeRestSeconds = "eyeRestSeconds"

    public static let standEnabled = "standEnabled"
    public static let standIntervalSeconds = "standIntervalSeconds"
    public static let standDurationSeconds = "standDurationSeconds"
    public static let standRoutine = "standRoutine"
    public static let standIntensity = "standIntensity"
    public static let standCustomStages = "standCustomStages"

    public static let showRestWindow = "showRestWindow"
    public static let restWindowTopmost = "restWindowTopmost"
    public static let notificationsEnabled = "notificationsEnabled"
    public static let restStyle = "restStyle"
    public static let menuBarMode = "menuBarMode"
    public static let menuBarIconStyle = "menuBarIconStyle"
    public static let launchAtLogin = "launchAtLogin"

    public static let autoFocusModeEnabled = "autoFocusModeEnabled"
    public static let calendarFocusModeEnabled = "calendarFocusModeEnabled"
    public static let presentationFocusModeEnabled = "presentationFocusModeEnabled"
    public static let quietHoursEnabled = "quietHoursEnabled"
    public static let quietHoursStartMinute = "quietHoursStartMinute"
    public static let quietHoursEndMinute = "quietHoursEndMinute"

    public static let focusAppTokens = "focusAppTokens"
    public static let autoPauseAppTokens = "autoPauseAppTokens"
    public static let ignoreAppTokens = "ignoreAppTokens"
    public static let calendarFocusTokens = "calendarFocusTokens"
    public static let calendarAutoPauseTokens = "calendarAutoPauseTokens"

    public static let checkinEnabled = "checkinEnabled"
    public static let checkinMinute = "checkinMinute"
    public static let checkinWeekdaysOnly = "checkinWeekdaysOnly"
    public static let checkinLastFiredDate = "checkinLastFiredDate"

    public static let eyeExerciseEnabled = "eyeExerciseEnabled"
    public static let eyeExerciseTimes = "eyeExerciseTimes"
    public static let eyeExerciseDurationSeconds = "eyeExerciseDurationSeconds"
    public static let eyeExerciseFiredDate = "eyeExerciseFiredDate"
    public static let eyeExerciseFiredMinutes = "eyeExerciseFiredMinutes"

    public static let quickSetupSeen = "quickSetupSeen"

    // v0.2.0 smart UX enhancements
    public static let preBreakNoticeEnabled = "preBreakNoticeEnabled"
    public static let preBreakNoticeSeconds = "preBreakNoticeSeconds"
    public static let idleDetectionEnabled = "idleDetectionEnabled"
    public static let idleThresholdMinutes = "idleThresholdMinutes"
    public static let soundEnabled = "soundEnabled"
    public static let multiMonitorOverlayEnabled = "multiMonitorOverlayEnabled"

    // Legacy keys
    public static let legacyWorkMinutes = "workMinutes"
    public static let legacyRestSeconds = "restSeconds"

    // Non-settings state
    public static let lastAutomationActionText = "lastAutomationActionText"
    public static let lastAutomationActionAt = "lastAutomationActionAt"
}

public enum DefaultAutomationTokens {
    public static let focusApps: [String] = [
        "us.zoom.xos", "zoom",
        "com.tencent.meeting", "com.tencent.wemeet", "腾讯会议", "voov",
        "com.microsoft.teams", "com.microsoft.teams2", "teams",
        "com.bytedance.feishu", "com.larksuite.lark", "feishu", "lark", "飞书",
        "com.alibaba.dingtalkmac", "dingtalk", "钉钉",
        "com.cisco.webexmeetingsapp", "webex",
        "com.skype.skype", "skype",
        "com.apple.iwork.keynote", "keynote",
        "com.microsoft.powerpoint", "powerpoint",
        "com.obsproject.obs-studio", "obs",
        "com.apple.facetime", "facetime"
    ]

    public static let autoPauseApps: [String] = [
        "com.apple.quicktimeplayerx", "quicktime",
        "com.colliderli.iina", "iina",
        "org.videolan.vlc", "vlc",
        "com.movist.mac", "movist",
        "com.plexapp.plex", "plex",
        "steam", "epic games", "battle.net", "riot client", "league of legends"
    ]

    public static let ignoreApps: [String] = []

    public static let calendarFocus: [String] = [
        "会议", "meeting", "同步", "sync", "站会", "standup",
        "评审", "review", "1:1", "one on one", "周会", "例会",
        "复盘", "retrospective", "planning"
    ]

    public static let calendarAutoPause: [String] = [
        "录制", "直播", "演讲", "演示", "presentation",
        "面试", "interview", "讲座", "webinar", "路演",
        "workshop", "录屏", "recording", "live", "streaming",
        "宣讲", "答辩", "defense", "考试", "exam"
    ]

    public static func sanitize(_ tokens: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for raw in tokens {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let key = trimmed.lowercased()
            if seen.insert(key).inserted {
                result.append(trimmed)
            }
        }
        return result
    }

    public static func parseCSVOrLines(_ text: String) -> [String] {
        let separators = CharacterSet(charactersIn: ",，\n\r;")
        let raw = text.components(separatedBy: separators)
        return sanitize(raw)
    }

    public static func append(_ additions: [String], to existing: [String]) -> [String] {
        sanitize(existing + additions)
    }
}

public struct EyeRestSettings: Equatable, Sendable {
    public var eyeEnabled: Bool = true
    public var eyeMode: EyeMode = .rule202020
    public var eyeFocusSeconds: Int = 20 * 60
    public var eyeRestSeconds: Int = 20

    public var standEnabled: Bool = true
    public var standIntervalSeconds: Int = 2 * 60 * 60
    public var standDurationSeconds: Int = 20 * 60
    public var standRoutine: StandRoutine = .balanced
    public var standIntensity: StandIntensity = .standard
    public var standCustomStagesText: String = ""

    public var showRestWindow: Bool = true
    public var restWindowTopmost: Bool = false
    public var notificationsEnabled: Bool = true
    public var restStyle: RestStyle = .breath
    public var menuBarMode: MenuBarMode = .smart
    public var menuBarIconStyle: MenuBarIconStyle = .ring
    public var launchAtLogin: Bool = false

    public var autoFocusModeEnabled: Bool = true
    public var calendarFocusModeEnabled: Bool = false
    public var presentationFocusModeEnabled: Bool = true
    public var quietHoursEnabled: Bool = false
    public var quietHoursStartMinute: Int = 22 * 60
    public var quietHoursEndMinute: Int = 7 * 60

    public var focusAppTokens: [String] = DefaultAutomationTokens.focusApps
    public var autoPauseAppTokens: [String] = DefaultAutomationTokens.autoPauseApps
    public var ignoreAppTokens: [String] = DefaultAutomationTokens.ignoreApps
    public var calendarFocusTokens: [String] = DefaultAutomationTokens.calendarFocus
    public var calendarAutoPauseTokens: [String] = DefaultAutomationTokens.calendarAutoPause

    public var checkinEnabled: Bool = true
    public var checkinMinute: Int = 8 * 60 + 59
    public var checkinWeekdaysOnly: Bool = true

    public var eyeExerciseEnabled: Bool = true
    public var eyeExerciseTimes: [Int] = [11 * 60, 16 * 60]
    public var eyeExerciseDurationSeconds: Int = 5 * 60

    public var quickSetupSeen: Bool = false

    // v0.2.0 smart UX enhancements
    public var preBreakNoticeEnabled: Bool = true
    public var preBreakNoticeSeconds: Int = 10
    public var idleDetectionEnabled: Bool = true
    public var idleThresholdMinutes: Int = 5
    public var soundEnabled: Bool = true
    public var multiMonitorOverlayEnabled: Bool = true

    public init() {}

    public mutating func clamp() {
        eyeFocusSeconds = min(max(eyeFocusSeconds, 10), 8 * 60 * 60)
        eyeRestSeconds = min(max(eyeRestSeconds, 10), 60 * 60)
        standIntervalSeconds = min(max(standIntervalSeconds, 10), 8 * 60 * 60)
        standDurationSeconds = min(max(standDurationSeconds, 10), 2 * 60 * 60)
        standCustomStagesText = RestStageLibrary.sanitizeCustomStagesText(standCustomStagesText)
        quietHoursStartMinute = TimeFormatting.sanitizeMinuteOfDay(quietHoursStartMinute)
        quietHoursEndMinute = TimeFormatting.sanitizeMinuteOfDay(quietHoursEndMinute)
        checkinMinute = TimeFormatting.sanitizeMinuteOfDay(checkinMinute)
        eyeExerciseTimes = Array(Set(eyeExerciseTimes.map { TimeFormatting.sanitizeMinuteOfDay($0) })).sorted().prefix(6).map { $0 }
        if eyeExerciseTimes.isEmpty {
            eyeExerciseTimes = [11 * 60, 16 * 60]
        }
        eyeExerciseDurationSeconds = min(max(eyeExerciseDurationSeconds, 60), 15 * 60)
        preBreakNoticeSeconds = min(max(preBreakNoticeSeconds, 5), 60)
        idleThresholdMinutes = min(max(idleThresholdMinutes, 1), 30)
        focusAppTokens = DefaultAutomationTokens.sanitize(focusAppTokens)
        autoPauseAppTokens = DefaultAutomationTokens.sanitize(autoPauseAppTokens)
        ignoreAppTokens = DefaultAutomationTokens.sanitize(ignoreAppTokens)
        calendarFocusTokens = DefaultAutomationTokens.sanitize(calendarFocusTokens)
        calendarAutoPauseTokens = DefaultAutomationTokens.sanitize(calendarAutoPauseTokens)
    }

    public mutating func applyEyePreset(_ mode: EyeMode) {
        eyeMode = mode
        switch mode {
        case .rule202020:
            eyeFocusSeconds = 20 * 60
            eyeRestSeconds = 20
        case .pomodoro:
            eyeFocusSeconds = 25 * 60
            eyeRestSeconds = 5 * 60
        case .custom:
            break
        }
    }

    public mutating func applyQuickProfile(_ profile: String) {
        switch profile.lowercased() {
        case "pomodoro":
            eyeEnabled = true
            applyEyePreset(.pomodoro)
            standEnabled = true
            standIntervalSeconds = 2 * 60 * 60
            standDurationSeconds = 15 * 60
            standRoutine = .reset
            showRestWindow = true
        case "stand":
            eyeEnabled = true
            applyEyePreset(.rule202020)
            standEnabled = true
            standIntervalSeconds = 60 * 60
            standDurationSeconds = 10 * 60
            standRoutine = .walk
            showRestWindow = true
        case "debug":
            eyeEnabled = true
            eyeMode = .custom
            eyeFocusSeconds = 10
            eyeRestSeconds = 10
            standEnabled = true
            standIntervalSeconds = 25
            standDurationSeconds = 10
            showRestWindow = true
        default: // balanced
            eyeEnabled = true
            applyEyePreset(.rule202020)
            standEnabled = true
            standIntervalSeconds = 2 * 60 * 60
            standDurationSeconds = 20 * 60
            standRoutine = .balanced
            showRestWindow = true
        }
        clamp()
    }

    public func toBackupDictionary() -> [String: Any] {
        [
            SettingsKeys.eyeEnabled: eyeEnabled,
            SettingsKeys.eyeMode: eyeMode.title,
            SettingsKeys.eyeFocusSeconds: eyeFocusSeconds,
            SettingsKeys.eyeRestSeconds: eyeRestSeconds,
            SettingsKeys.standEnabled: standEnabled,
            SettingsKeys.standIntervalSeconds: standIntervalSeconds,
            SettingsKeys.standDurationSeconds: standDurationSeconds,
            SettingsKeys.standRoutine: standRoutine.title,
            SettingsKeys.standIntensity: standIntensity.title,
            SettingsKeys.standCustomStages: standCustomStagesText,
            SettingsKeys.showRestWindow: showRestWindow,
            SettingsKeys.restWindowTopmost: restWindowTopmost,
            SettingsKeys.notificationsEnabled: notificationsEnabled,
            SettingsKeys.restStyle: restStyle.title,
            SettingsKeys.menuBarMode: menuBarMode.title,
            SettingsKeys.menuBarIconStyle: menuBarIconStyle.rawValue,
            SettingsKeys.launchAtLogin: launchAtLogin,
            SettingsKeys.autoFocusModeEnabled: autoFocusModeEnabled,
            SettingsKeys.calendarFocusModeEnabled: calendarFocusModeEnabled,
            SettingsKeys.presentationFocusModeEnabled: presentationFocusModeEnabled,
            SettingsKeys.quietHoursEnabled: quietHoursEnabled,
            "quietHoursStart": TimeFormatting.formatMinuteOfDay(quietHoursStartMinute),
            "quietHoursEnd": TimeFormatting.formatMinuteOfDay(quietHoursEndMinute),
            SettingsKeys.checkinEnabled: checkinEnabled,
            "checkinTime": TimeFormatting.formatMinuteOfDay(checkinMinute),
            SettingsKeys.checkinWeekdaysOnly: checkinWeekdaysOnly,
            SettingsKeys.eyeExerciseEnabled: eyeExerciseEnabled,
            SettingsKeys.eyeExerciseTimes: eyeExerciseTimes.map { TimeFormatting.formatMinuteOfDay($0) },
            SettingsKeys.eyeExerciseDurationSeconds: eyeExerciseDurationSeconds,
            SettingsKeys.focusAppTokens: focusAppTokens,
            SettingsKeys.autoPauseAppTokens: autoPauseAppTokens,
            SettingsKeys.ignoreAppTokens: ignoreAppTokens,
            SettingsKeys.calendarFocusTokens: calendarFocusTokens,
            SettingsKeys.calendarAutoPauseTokens: calendarAutoPauseTokens,
            SettingsKeys.preBreakNoticeEnabled: preBreakNoticeEnabled,
            SettingsKeys.preBreakNoticeSeconds: preBreakNoticeSeconds,
            SettingsKeys.idleDetectionEnabled: idleDetectionEnabled,
            SettingsKeys.idleThresholdMinutes: idleThresholdMinutes,
            SettingsKeys.soundEnabled: soundEnabled,
            SettingsKeys.multiMonitorOverlayEnabled: multiMonitorOverlayEnabled
        ]
    }

    public mutating func applyBackupDictionary(_ dict: [String: Any]) {
        if let v = dict[SettingsKeys.eyeEnabled] as? Bool { eyeEnabled = v }
        if let v = dict[SettingsKeys.eyeMode] { eyeMode = EyeMode.fromBackupValue(v, fallback: eyeMode) }
        if let v = dict[SettingsKeys.eyeFocusSeconds] as? Int { eyeFocusSeconds = v }
        if let v = dict[SettingsKeys.eyeRestSeconds] as? Int { eyeRestSeconds = v }

        if let v = dict[SettingsKeys.standEnabled] as? Bool { standEnabled = v }
        if let v = dict[SettingsKeys.standIntervalSeconds] as? Int { standIntervalSeconds = v }
        if let v = dict[SettingsKeys.standDurationSeconds] as? Int { standDurationSeconds = v }
        if let v = dict[SettingsKeys.standRoutine] { standRoutine = StandRoutine.fromBackupValue(v, fallback: standRoutine) }
        if let v = dict[SettingsKeys.standIntensity] { standIntensity = StandIntensity.fromBackupValue(v, fallback: standIntensity) }
        if let v = dict[SettingsKeys.standCustomStages] as? String { standCustomStagesText = v }

        if let v = dict[SettingsKeys.showRestWindow] as? Bool { showRestWindow = v }
        if let v = dict[SettingsKeys.restWindowTopmost] as? Bool { restWindowTopmost = v }
        if let v = dict[SettingsKeys.notificationsEnabled] as? Bool { notificationsEnabled = v }
        if let v = dict[SettingsKeys.restStyle] { restStyle = RestStyle.fromBackupValue(v, fallback: restStyle) }
        if let v = dict[SettingsKeys.menuBarMode] { menuBarMode = MenuBarMode.fromBackupValue(v, fallback: menuBarMode) }
        if let v = dict[SettingsKeys.menuBarIconStyle] as? Int, let style = MenuBarIconStyle(rawValue: v) { menuBarIconStyle = style }
        if let v = dict[SettingsKeys.launchAtLogin] as? Bool { launchAtLogin = v }

        if let v = dict[SettingsKeys.autoFocusModeEnabled] as? Bool { autoFocusModeEnabled = v }
        if let v = dict[SettingsKeys.calendarFocusModeEnabled] as? Bool { calendarFocusModeEnabled = v }
        if let v = dict[SettingsKeys.presentationFocusModeEnabled] as? Bool { presentationFocusModeEnabled = v }
        if let v = dict[SettingsKeys.quietHoursEnabled] as? Bool { quietHoursEnabled = v }
        if let v = dict["quietHoursStart"] as? String {
            quietHoursStartMinute = TimeFormatting.parseMinuteOfDay(v, fallback: quietHoursStartMinute)
        }
        if let v = dict["quietHoursEnd"] as? String {
            quietHoursEndMinute = TimeFormatting.parseMinuteOfDay(v, fallback: quietHoursEndMinute)
        }

        if let v = dict[SettingsKeys.checkinEnabled] as? Bool { checkinEnabled = v }
        if let v = dict["checkinTime"] as? String {
            checkinMinute = TimeFormatting.parseMinuteOfDay(v, fallback: checkinMinute)
        }
        if let v = dict[SettingsKeys.checkinWeekdaysOnly] as? Bool { checkinWeekdaysOnly = v }
        if let v = dict[SettingsKeys.eyeExerciseEnabled] as? Bool { eyeExerciseEnabled = v }
        if let rawTimes = dict[SettingsKeys.eyeExerciseTimes] as? [String] {
            let parsed = rawTimes.map { TimeFormatting.parseMinuteOfDay($0, fallback: 11 * 60) }
            if !parsed.isEmpty { eyeExerciseTimes = parsed }
        } else if let rawInts = dict[SettingsKeys.eyeExerciseTimes] as? [Int], !rawInts.isEmpty {
            eyeExerciseTimes = rawInts
        }
        if let v = dict[SettingsKeys.eyeExerciseDurationSeconds] as? Int { eyeExerciseDurationSeconds = v }

        if let v = dict[SettingsKeys.focusAppTokens] as? [String] { focusAppTokens = v }
        if let v = dict[SettingsKeys.autoPauseAppTokens] as? [String] { autoPauseAppTokens = v }
        if let v = dict[SettingsKeys.ignoreAppTokens] as? [String] { ignoreAppTokens = v }
        if let v = dict[SettingsKeys.calendarFocusTokens] as? [String] { calendarFocusTokens = v }
        if let v = dict[SettingsKeys.calendarAutoPauseTokens] as? [String] { calendarAutoPauseTokens = v }

        if let v = dict[SettingsKeys.preBreakNoticeEnabled] as? Bool { preBreakNoticeEnabled = v }
        if let v = dict[SettingsKeys.preBreakNoticeSeconds] as? Int { preBreakNoticeSeconds = v }
        if let v = dict[SettingsKeys.idleDetectionEnabled] as? Bool { idleDetectionEnabled = v }
        if let v = dict[SettingsKeys.idleThresholdMinutes] as? Int { idleThresholdMinutes = v }
        if let v = dict[SettingsKeys.soundEnabled] as? Bool { soundEnabled = v }
        if let v = dict[SettingsKeys.multiMonitorOverlayEnabled] as? Bool { multiMonitorOverlayEnabled = v }

        clamp()
    }
}

public final class SettingsStore {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        registerDefaults()
    }

    private func registerDefaults() {
        defaults.register(defaults: [
            SettingsKeys.eyeEnabled: true,
            SettingsKeys.eyeMode: EyeMode.rule202020.rawValue,
            SettingsKeys.eyeFocusSeconds: 20 * 60,
            SettingsKeys.eyeRestSeconds: 20,
            SettingsKeys.standEnabled: true,
            SettingsKeys.standIntervalSeconds: 2 * 60 * 60,
            SettingsKeys.standDurationSeconds: 20 * 60,
            SettingsKeys.standRoutine: StandRoutine.balanced.rawValue,
            SettingsKeys.standIntensity: StandIntensity.standard.rawValue,
            SettingsKeys.standCustomStages: "",
            SettingsKeys.showRestWindow: true,
            SettingsKeys.restWindowTopmost: false,
            SettingsKeys.notificationsEnabled: true,
            SettingsKeys.restStyle: RestStyle.breath.rawValue,
            SettingsKeys.menuBarMode: MenuBarMode.smart.rawValue,
            SettingsKeys.menuBarIconStyle: MenuBarIconStyle.ring.rawValue,
            SettingsKeys.launchAtLogin: false,
            SettingsKeys.autoFocusModeEnabled: true,
            SettingsKeys.calendarFocusModeEnabled: false,
            SettingsKeys.presentationFocusModeEnabled: true,
            SettingsKeys.quietHoursEnabled: false,
            SettingsKeys.quietHoursStartMinute: 22 * 60,
            SettingsKeys.quietHoursEndMinute: 7 * 60,
            SettingsKeys.focusAppTokens: DefaultAutomationTokens.focusApps,
            SettingsKeys.autoPauseAppTokens: DefaultAutomationTokens.autoPauseApps,
            SettingsKeys.ignoreAppTokens: DefaultAutomationTokens.ignoreApps,
            SettingsKeys.calendarFocusTokens: DefaultAutomationTokens.calendarFocus,
            SettingsKeys.calendarAutoPauseTokens: DefaultAutomationTokens.calendarAutoPause,
            SettingsKeys.checkinEnabled: true,
            SettingsKeys.checkinMinute: 8 * 60 + 59,
            SettingsKeys.checkinWeekdaysOnly: true,
            SettingsKeys.eyeExerciseEnabled: true,
            SettingsKeys.eyeExerciseTimes: [11 * 60, 16 * 60],
            SettingsKeys.eyeExerciseDurationSeconds: 5 * 60,
            SettingsKeys.quickSetupSeen: false,
            SettingsKeys.preBreakNoticeEnabled: true,
            SettingsKeys.preBreakNoticeSeconds: 10,
            SettingsKeys.idleDetectionEnabled: true,
            SettingsKeys.idleThresholdMinutes: 5,
            SettingsKeys.soundEnabled: true,
            SettingsKeys.multiMonitorOverlayEnabled: true
        ])
    }

    public func load() -> EyeRestSettings {
        var s = EyeRestSettings()
        s.eyeEnabled = defaults.bool(forKey: SettingsKeys.eyeEnabled)
        s.eyeMode = EyeMode(rawValue: defaults.integer(forKey: SettingsKeys.eyeMode)) ?? .rule202020
        s.eyeFocusSeconds = defaults.integer(forKey: SettingsKeys.eyeFocusSeconds)
        s.eyeRestSeconds = defaults.integer(forKey: SettingsKeys.eyeRestSeconds)

        if s.eyeFocusSeconds <= 0 {
            let legacy = defaults.integer(forKey: SettingsKeys.legacyWorkMinutes)
            s.eyeFocusSeconds = max(1, legacy > 0 ? legacy : 20) * 60
        }
        if s.eyeRestSeconds <= 0 {
            let legacy = defaults.integer(forKey: SettingsKeys.legacyRestSeconds)
            s.eyeRestSeconds = max(20, legacy)
        }

        s.standEnabled = defaults.bool(forKey: SettingsKeys.standEnabled)
        s.standIntervalSeconds = defaults.integer(forKey: SettingsKeys.standIntervalSeconds)
        s.standDurationSeconds = defaults.integer(forKey: SettingsKeys.standDurationSeconds)
        s.standRoutine = StandRoutine(rawValue: defaults.integer(forKey: SettingsKeys.standRoutine)) ?? .balanced
        s.standIntensity = StandIntensity(rawValue: defaults.integer(forKey: SettingsKeys.standIntensity)) ?? .standard
        s.standCustomStagesText = defaults.string(forKey: SettingsKeys.standCustomStages) ?? ""

        s.showRestWindow = defaults.bool(forKey: SettingsKeys.showRestWindow)
        s.restWindowTopmost = defaults.bool(forKey: SettingsKeys.restWindowTopmost)
        s.notificationsEnabled = defaults.bool(forKey: SettingsKeys.notificationsEnabled)
        s.restStyle = RestStyle(rawValue: defaults.integer(forKey: SettingsKeys.restStyle)) ?? .breath
        s.menuBarMode = MenuBarMode(rawValue: defaults.integer(forKey: SettingsKeys.menuBarMode)) ?? .smart
        s.menuBarIconStyle = MenuBarIconStyle(rawValue: defaults.integer(forKey: SettingsKeys.menuBarIconStyle)) ?? .ring
        s.launchAtLogin = defaults.bool(forKey: SettingsKeys.launchAtLogin)

        s.autoFocusModeEnabled = defaults.bool(forKey: SettingsKeys.autoFocusModeEnabled)
        s.calendarFocusModeEnabled = defaults.bool(forKey: SettingsKeys.calendarFocusModeEnabled)
        s.presentationFocusModeEnabled = defaults.bool(forKey: SettingsKeys.presentationFocusModeEnabled)
        s.quietHoursEnabled = defaults.bool(forKey: SettingsKeys.quietHoursEnabled)
        s.quietHoursStartMinute = defaults.integer(forKey: SettingsKeys.quietHoursStartMinute)
        s.quietHoursEndMinute = defaults.integer(forKey: SettingsKeys.quietHoursEndMinute)

        s.focusAppTokens = defaults.stringArray(forKey: SettingsKeys.focusAppTokens) ?? DefaultAutomationTokens.focusApps
        s.autoPauseAppTokens = defaults.stringArray(forKey: SettingsKeys.autoPauseAppTokens) ?? DefaultAutomationTokens.autoPauseApps
        s.ignoreAppTokens = defaults.stringArray(forKey: SettingsKeys.ignoreAppTokens) ?? DefaultAutomationTokens.ignoreApps
        s.calendarFocusTokens = defaults.stringArray(forKey: SettingsKeys.calendarFocusTokens) ?? DefaultAutomationTokens.calendarFocus
        s.calendarAutoPauseTokens = defaults.stringArray(forKey: SettingsKeys.calendarAutoPauseTokens) ?? DefaultAutomationTokens.calendarAutoPause

        s.checkinEnabled = defaults.bool(forKey: SettingsKeys.checkinEnabled)
        s.checkinMinute = defaults.integer(forKey: SettingsKeys.checkinMinute)
        s.checkinWeekdaysOnly = defaults.bool(forKey: SettingsKeys.checkinWeekdaysOnly)
        s.eyeExerciseEnabled = defaults.bool(forKey: SettingsKeys.eyeExerciseEnabled)
        if let times = defaults.array(forKey: SettingsKeys.eyeExerciseTimes) as? [Int], !times.isEmpty {
            s.eyeExerciseTimes = times
        } else {
            s.eyeExerciseTimes = [11 * 60, 16 * 60]
        }
        s.eyeExerciseDurationSeconds = defaults.integer(forKey: SettingsKeys.eyeExerciseDurationSeconds)
        s.quickSetupSeen = defaults.bool(forKey: SettingsKeys.quickSetupSeen)

        s.preBreakNoticeEnabled = defaults.bool(forKey: SettingsKeys.preBreakNoticeEnabled)
        s.preBreakNoticeSeconds = defaults.integer(forKey: SettingsKeys.preBreakNoticeSeconds)
        s.idleDetectionEnabled = defaults.bool(forKey: SettingsKeys.idleDetectionEnabled)
        s.idleThresholdMinutes = defaults.integer(forKey: SettingsKeys.idleThresholdMinutes)
        s.soundEnabled = defaults.bool(forKey: SettingsKeys.soundEnabled)
        s.multiMonitorOverlayEnabled = defaults.bool(forKey: SettingsKeys.multiMonitorOverlayEnabled)

        s.clamp()
        return s
    }

    public func save(_ settings: EyeRestSettings) {
        var s = settings
        s.clamp()

        defaults.set(s.eyeEnabled, forKey: SettingsKeys.eyeEnabled)
        defaults.set(s.eyeMode.rawValue, forKey: SettingsKeys.eyeMode)
        defaults.set(s.eyeFocusSeconds, forKey: SettingsKeys.eyeFocusSeconds)
        defaults.set(s.eyeRestSeconds, forKey: SettingsKeys.eyeRestSeconds)

        defaults.set(s.standEnabled, forKey: SettingsKeys.standEnabled)
        defaults.set(s.standIntervalSeconds, forKey: SettingsKeys.standIntervalSeconds)
        defaults.set(s.standDurationSeconds, forKey: SettingsKeys.standDurationSeconds)
        defaults.set(s.standRoutine.rawValue, forKey: SettingsKeys.standRoutine)
        defaults.set(s.standIntensity.rawValue, forKey: SettingsKeys.standIntensity)
        defaults.set(s.standCustomStagesText, forKey: SettingsKeys.standCustomStages)

        defaults.set(s.showRestWindow, forKey: SettingsKeys.showRestWindow)
        defaults.set(s.restWindowTopmost, forKey: SettingsKeys.restWindowTopmost)
        defaults.set(s.notificationsEnabled, forKey: SettingsKeys.notificationsEnabled)
        defaults.set(s.restStyle.rawValue, forKey: SettingsKeys.restStyle)
        defaults.set(s.menuBarMode.rawValue, forKey: SettingsKeys.menuBarMode)
        defaults.set(s.menuBarIconStyle.rawValue, forKey: SettingsKeys.menuBarIconStyle)
        defaults.set(s.launchAtLogin, forKey: SettingsKeys.launchAtLogin)

        defaults.set(s.autoFocusModeEnabled, forKey: SettingsKeys.autoFocusModeEnabled)
        defaults.set(s.calendarFocusModeEnabled, forKey: SettingsKeys.calendarFocusModeEnabled)
        defaults.set(s.presentationFocusModeEnabled, forKey: SettingsKeys.presentationFocusModeEnabled)
        defaults.set(s.quietHoursEnabled, forKey: SettingsKeys.quietHoursEnabled)
        defaults.set(s.quietHoursStartMinute, forKey: SettingsKeys.quietHoursStartMinute)
        defaults.set(s.quietHoursEndMinute, forKey: SettingsKeys.quietHoursEndMinute)

        defaults.set(s.focusAppTokens, forKey: SettingsKeys.focusAppTokens)
        defaults.set(s.autoPauseAppTokens, forKey: SettingsKeys.autoPauseAppTokens)
        defaults.set(s.ignoreAppTokens, forKey: SettingsKeys.ignoreAppTokens)
        defaults.set(s.calendarFocusTokens, forKey: SettingsKeys.calendarFocusTokens)
        defaults.set(s.calendarAutoPauseTokens, forKey: SettingsKeys.calendarAutoPauseTokens)

        defaults.set(s.checkinEnabled, forKey: SettingsKeys.checkinEnabled)
        defaults.set(s.checkinMinute, forKey: SettingsKeys.checkinMinute)
        defaults.set(s.checkinWeekdaysOnly, forKey: SettingsKeys.checkinWeekdaysOnly)
        defaults.set(s.eyeExerciseEnabled, forKey: SettingsKeys.eyeExerciseEnabled)
        defaults.set(s.eyeExerciseTimes, forKey: SettingsKeys.eyeExerciseTimes)
        defaults.set(s.eyeExerciseDurationSeconds, forKey: SettingsKeys.eyeExerciseDurationSeconds)
        defaults.set(s.quickSetupSeen, forKey: SettingsKeys.quickSetupSeen)

        defaults.set(s.preBreakNoticeEnabled, forKey: SettingsKeys.preBreakNoticeEnabled)
        defaults.set(s.preBreakNoticeSeconds, forKey: SettingsKeys.preBreakNoticeSeconds)
        defaults.set(s.idleDetectionEnabled, forKey: SettingsKeys.idleDetectionEnabled)
        defaults.set(s.idleThresholdMinutes, forKey: SettingsKeys.idleThresholdMinutes)
        defaults.set(s.soundEnabled, forKey: SettingsKeys.soundEnabled)
        defaults.set(s.multiMonitorOverlayEnabled, forKey: SettingsKeys.multiMonitorOverlayEnabled)
    }
}
