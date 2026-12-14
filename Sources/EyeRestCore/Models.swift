import AppKit
import Foundation

public enum Brand {
    public static let name = "松一下"
    public static let bundleIdentifier = "local.codex.eyerest"
    public static let urlScheme = "songyixia"
    public static let repositoryURL = URL(string: "https://github.com/passionate11/-")!
    public static let releasesLatestAPIURL = URL(string: "https://api.github.com/repos/passionate11/-/releases/latest")!
    public static let releasesPageURL = URL(string: "https://github.com/passionate11/-/releases/latest")!
    public static let openSettingsDistributedNotification = Notification.Name("local.codex.eyerest.open-settings")
}

public enum ReminderKind: Int, CaseIterable, Codable, Sendable {
    case eye = 0
    case stand = 1
    case eyeExercise = 2

    public var title: String {
        switch self {
        case .eye: "眼睛休息"
        case .stand: "站立活动"
        case .eyeExercise: "眼保健操"
        }
    }

    public var shortTitle: String {
        switch self {
        case .eye: "眼睛"
        case .stand: "站立"
        case .eyeExercise: "眼操"
        }
    }

    public var symbolName: String {
        switch self {
        case .eye: "eye"
        case .stand: "figure.stand"
        case .eyeExercise: "hand.raised.fingers.spread"
        }
    }
}

public enum EyeMode: Int, CaseIterable, Codable, Identifiable, Sendable {
    case rule202020 = 0
    case pomodoro = 1
    case custom = 2

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .rule202020: "20-20-20"
        case .pomodoro: "番茄钟"
        case .custom: "自定义"
        }
    }

    public var subtitle: String {
        switch self {
        case .rule202020: "专注 20 分钟，远眺 20 秒"
        case .pomodoro: "专注 25 分钟，离开屏幕 5 分钟"
        case .custom: "自由设置专注与休息时长"
        }
    }

    public static func fromBackupValue(_ value: Any, fallback: EyeMode) -> EyeMode {
        if let intValue = value as? Int, let mode = EyeMode(rawValue: intValue) {
            return mode
        }
        if let text = value as? String {
            let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if normalized.contains("番茄") || normalized.contains("pomodoro") { return .pomodoro }
            if normalized.contains("自定义") || normalized.contains("custom") { return .custom }
            if normalized.contains("20") { return .rule202020 }
            if let intValue = Int(normalized), let mode = EyeMode(rawValue: intValue) { return mode }
        }
        return fallback
    }
}

public enum RestStyle: Int, CaseIterable, Codable, Identifiable, Sendable {
    case breath = 0
    case forest = 1
    case pixel = 2
    case toy = 3
    case night = 4

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .breath: "极简呼吸"
        case .forest: "松弛森林"
        case .pixel: "像素窗边"
        case .toy: "软糖玩具"
        case .night: "夜间护眼"
        }
    }

    public var tagline: String {
        switch self {
        case .breath: "清透留白 · 缓慢呼吸"
        case .forest: "柔和林荫 · 放松视神经"
        case .pixel: "复古窗景 · 轻快提醒"
        case .toy: "暖调奶油 · 温柔陪伴"
        case .night: "低亮深蓝 · 暗光护眼"
        }
    }

    public static func fromBackupValue(_ value: Any, fallback: RestStyle) -> RestStyle {
        if let intValue = value as? Int, let style = RestStyle(rawValue: intValue) {
            return style
        }
        if let text = value as? String {
            let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if normalized.contains("森林") || normalized.contains("forest") { return .forest }
            if normalized.contains("像素") || normalized.contains("pixel") { return .pixel }
            if normalized.contains("软糖") || normalized.contains("玩具") || normalized.contains("toy") { return .toy }
            if normalized.contains("夜") || normalized.contains("night") { return .night }
            if normalized.contains("极简") || normalized.contains("呼吸") || normalized.contains("breath") { return .breath }
            if let intValue = Int(normalized), let style = RestStyle(rawValue: intValue) { return style }
        }
        return fallback
    }
}

public enum MenuBarIconStyle: Int, CaseIterable, Codable, Identifiable, Sendable {
    case ring = 0
    case calmLid = 1
    case leaf = 2
    case horizon = 3

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .ring: "呼吸进度环"
        case .calmLid: "闭目养神"
        case .leaf: "松叶"
        case .horizon: "远眺地平线"
        }
    }
}

public enum MenuBarMode: Int, CaseIterable, Codable, Identifiable, Sendable {
    case both = 0
    case eye = 1
    case stand = 2
    case compact = 3
    case smart = 4

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .both: "眼睛 + 站立"
        case .eye: "只显示眼睛"
        case .stand: "只显示站立"
        case .compact: "极简图标"
        case .smart: "智能轮换"
        }
    }

    public static func fromBackupValue(_ value: Any, fallback: MenuBarMode) -> MenuBarMode {
        if let intValue = value as? Int, let mode = MenuBarMode(rawValue: intValue) {
            return mode
        }
        if let text = value as? String {
            let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if normalized.contains("只") && normalized.contains("眼") || normalized == "eye" { return .eye }
            if normalized.contains("只") && normalized.contains("站") || normalized == "stand" { return .stand }
            if normalized.contains("极简") || normalized.contains("图标") || normalized == "compact" { return .compact }
            if normalized.contains("智能") || normalized.contains("轮换") || normalized == "smart" { return .smart }
            if normalized.contains("眼") && normalized.contains("站") || normalized == "both" { return .both }
            if let intValue = Int(normalized), let mode = MenuBarMode(rawValue: intValue) { return mode }
        }
        return fallback
    }
}

public enum StandRoutine: Int, CaseIterable, Codable, Identifiable, Sendable {
    case balanced = 0
    case neckShoulder = 1
    case walk = 2
    case reset = 3

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .balanced: "均衡活动"
        case .neckShoulder: "肩颈舒展"
        case .walk: "走动循环"
        case .reset: "恢复放松"
        }
    }

    public var summary: String {
        switch self {
        case .balanced: "起身、绕肩、走一小圈并喝水。"
        case .neckShoulder: "重点松开含胸、肩颈和上背压力。"
        case .walk: "离开桌边走动、提踵并活动脚踝。"
        case .reset: "放慢呼吸、看向远处、轻量重启。"
        }
    }

    public static func fromBackupValue(_ value: Any, fallback: StandRoutine) -> StandRoutine {
        if let intValue = value as? Int, let routine = StandRoutine(rawValue: intValue) {
            return routine
        }
        if let text = value as? String {
            let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if normalized.contains("肩颈") || normalized.contains("neck") { return .neckShoulder }
            if normalized.contains("走动") || normalized.contains("walk") { return .walk }
            if normalized.contains("恢复") || normalized.contains("放松") || normalized.contains("reset") { return .reset }
            if normalized.contains("均衡") || normalized.contains("balanced") { return .balanced }
            if let intValue = Int(normalized), let routine = StandRoutine(rawValue: intValue) { return routine }
        }
        return fallback
    }
}

public enum StandIntensity: Int, CaseIterable, Codable, Identifiable, Sendable {
    case gentle = 0
    case standard = 1
    case active = 2

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .gentle: "轻柔"
        case .standard: "标准"
        case .active: "活动一点"
        }
    }

    public var suffix: String {
        switch self {
        case .gentle: "幅度小一点，舒服最重要。"
        case .standard: "按自然节奏舒展即可。"
        case .active: "可以多走几步，稍微加大拉伸幅度。"
        }
    }

    public func adjustedSuggestion(_ suggestion: String) -> String {
        switch self {
        case .gentle:
            return "\(suggestion)（放慢幅度）"
        case .standard:
            return suggestion
        case .active:
            return "\(suggestion)（多做 2 组）"
        }
    }

    public static func fromBackupValue(_ value: Any, fallback: StandIntensity) -> StandIntensity {
        if let intValue = value as? Int, let intensity = StandIntensity(rawValue: intValue) {
            return intensity
        }
        if let text = value as? String {
            let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if normalized.contains("轻") || normalized.contains("gentle") { return .gentle }
            if normalized.contains("活动") || normalized.contains("active") { return .active }
            if normalized.contains("标准") || normalized.contains("standard") { return .standard }
            if let intValue = Int(normalized), let intensity = StandIntensity(rawValue: intValue) { return intensity }
        }
        return fallback
    }
}

public struct RestStage: Equatable, Sendable {
    public let title: String
    public let message: String
    public let suggestion: String
    public let symbolName: String

    public init(title: String, message: String, suggestion: String, symbolName: String) {
        self.title = title
        self.message = message
        self.suggestion = suggestion
        self.symbolName = symbolName
    }
}

public enum RestStageLibrary {
    public static func sanitizeCustomStagesText(_ text: String) -> String {
        let lines = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return Array(lines.prefix(8)).joined(separator: "\n")
    }

    public static func parseCustomStages(_ text: String) -> [(title: String, suggestion: String)] {
        let cleaned = sanitizeCustomStagesText(text)
        guard !cleaned.isEmpty else { return [] }
        return cleaned.split(separator: "\n").enumerated().map { idx, rawLine in
            let line = String(rawLine)
            let separators: [Character] = ["：", ":", "|", "-"]
            for sep in separators {
                if let sepIdx = line.firstIndex(of: sep) {
                    let left = line[..<sepIdx].trimmingCharacters(in: .whitespacesAndNewlines)
                    let right = line[line.index(after: sepIdx)...].trimmingCharacters(in: .whitespacesAndNewlines)
                    if !left.isEmpty && !right.isEmpty {
                        return (String(left.prefix(12)), right)
                    }
                }
            }
            return ("阶段 \(idx + 1)", line)
        }
    }

    public static func stages(for kind: ReminderKind, settings: EyeRestSettings) -> [RestStage] {
        switch kind {
        case .stand:
            let custom = parseCustomStages(settings.standCustomStagesText)
            if !custom.isEmpty {
                let symbols = ["figure.stand", "arrow.triangle.2.circlepath", "figure.walk", "wind", "checkmark.circle"]
                return custom.enumerated().map { idx, item in
                    RestStage(
                        title: item.title,
                        message: item.suggestion,
                        suggestion: settings.standIntensity.adjustedSuggestion(item.suggestion),
                        symbolName: symbols[idx % symbols.count]
                    )
                }
            }
            let raw: [(String, String, String, String)] = switch settings.standRoutine {
            case .neckShoulder:
                [
                    ("抬胸", "先站高一点，让胸口离开桌面姿势。", "双脚踩稳，胸口向上，肩膀自然落下。", "figure.stand"),
                    ("肩绕", "肩膀慢慢向后绕圈，动作小一点也可以。", "肩膀向后绕 8 圈，再向前绕 5 圈。", "arrow.triangle.2.circlepath"),
                    ("颈侧", "头轻轻侧向一边，别压迫颈部。", "左右侧颈各停 2 次，只做到舒服的位置。", "person.crop.circle"),
                    ("胸背", "双手向后打开，让上背从含胸里出来。", "双手在身后轻轻打开，深呼吸 4 次。", "figure.strengthtraining.traditional"),
                    ("收尾", "放松下巴和肩膀，再慢慢回到桌前。", "下巴微收，肩膀放低，确认脖子轻一点。", "checkmark.circle")
                ]
            case .walk:
                [
                    ("起身", "从椅子上离开，别急着回到屏幕前。", "站起来，离开桌边至少几步。", "figure.stand"),
                    ("走动", "走到房间另一侧，让腰背和腿真的动起来。", "走 20 到 40 步，经过窗边就看一眼远处。", "figure.walk"),
                    ("腿部", "活动大腿和小腿，打断久坐的僵硬。", "轻轻提踵 10 次，膝盖保持放松。", "figure.walk.motion"),
                    ("脚踝", "脚踝转一转，顺便让小腿放松。", "左右脚踝各绕 8 圈，脚尖点地也行。", "figure.cooldown"),
                    ("回桌", "回到桌前前，先把下一件事想清楚。", "慢慢走回桌前，只带回下一件小事。", "checkmark.circle")
                ]
            case .reset:
                [
                    ("站稳", "这次不用强度，先让身体从座位里出来。", "双脚踩稳，手离开键盘，停 3 秒。", "figure.stand"),
                    ("呼吸", "把呼吸放慢，肩膀跟着落下来。", "吸气 4 拍，呼气 6 拍，重复 4 次。", "wind"),
                    ("远眺", "看向远处，把注意力从屏幕里拿出来。", "看向 6 米外或窗外，不急着聚焦。", "eye"),
                    ("补水", "喝几口水，给自己一个轻量重启。", "喝水，顺便放松手腕和下巴。", "drop.fill"),
                    ("收尾", "确认身体和注意力都松一点，再继续。", "给下一段工作定一个很小的起点。", "checkmark.circle")
                ]
            case .balanced:
                [
                    ("起身", "先站稳，离开椅背，膝盖微松。", "双脚踩稳地面，离开椅背。", "figure.stand"),
                    ("肩颈", "肩膀向后绕圈，脖子慢慢转动。", "肩膀向后绕 5 圈，左右转头各 3 次。", "arrow.triangle.2.circlepath"),
                    ("走动", "离开桌边走一小圈，让腰背换个姿势。", "走到窗边或房间另一侧，再走回来。", "figure.walk"),
                    ("补水", "喝几口水，活动脚踝和小腿。", "喝水，顺便活动脚踝和小腿。", "drop.fill"),
                    ("收尾", "深呼吸，确认身体轻一点再回来。", "深呼吸 4 次，慢慢回到桌前。", "wind")
                ]
            }
            return raw.map {
                RestStage(
                    title: $0.0,
                    message: $0.1,
                    suggestion: settings.standIntensity.adjustedSuggestion($0.2),
                    symbolName: $0.3
                )
            }

        case .eyeExercise:
            return [
                RestStage(
                    title: "攒竹穴",
                    message: "第一节 · 按揉攒竹穴（眉头内侧凹陷处），闭上双眼放松眉心。",
                    suggestion: "双手大拇指轻按眉头内侧凹陷，其余四指自然贴额，轻柔画圈按揉。",
                    symbolName: "1.circle.fill"
                ),
                RestStage(
                    title: "睛明穴",
                    message: "第二节 · 按压睛明穴（内眼角稍上方鼻梁两侧），配合缓慢呼吸。",
                    suggestion: "拇指与食指轻捏鼻梁内眼角凹陷处，向下轻按再向上轻提，一按一松。",
                    symbolName: "2.circle.fill"
                ),
                RestStage(
                    title: "四白穴",
                    message: "第三节 · 按揉四白穴（瞳孔直下约一横指的颧骨凹陷处）。",
                    suggestion: "双手食指轻按颧骨下方四白穴，温和画圈按揉，缓解眼周酸胀。",
                    symbolName: "3.circle.fill"
                ),
                RestStage(
                    title: "太阳穴·刮眼眶",
                    message: "第四节 · 按揉太阳穴并轻刮上眼眶，最后搓热掌心轻敷双眼。",
                    suggestion: "大拇指轻揉太阳穴，弯曲食指侧面从眉头顺眉骨轻刮至眉梢，掌心温敷收尾。",
                    symbolName: "4.circle.fill"
                )
            ]

        case .eye:
            if settings.eyeMode == .pomodoro {
                return [
                    RestStage(title: "离屏", message: "站起来、喝水、走几步。下一轮专注会更轻松。", suggestion: "先把手从键盘上拿开，离开屏幕。", symbolName: "timer"),
                    RestStage(title: "补水", message: "补一口水，让喉咙和眼睛都松一口气。", suggestion: "喝几口水，顺便看向远处。", symbolName: "drop.fill"),
                    RestStage(title: "走动", message: "走动一小圈，给注意力换一轮空气。", suggestion: "站起来走 20 步，让注意力重启。", symbolName: "figure.walk"),
                    RestStage(title: "收尾", message: "准备好再坐回屏幕前。", suggestion: "回来前只想好下一件小事。", symbolName: "checkmark.circle")
                ]
            }
            return [
                RestStage(title: "远眺", message: "抬头眺望远方，让眼睛从屏幕焦距里出来。", suggestion: "把视线投到 6 米外，不盯屏幕边缘。", symbolName: "eye"),
                RestStage(title: "眨眼", message: "慢慢眨眼，让眼表重新湿润。", suggestion: "慢慢眨眼 5 次，让眼球湿润一点。", symbolName: "sparkles"),
                RestStage(title: "放焦", message: "放松眼周和眉心，不必用力盯住任何物体。", suggestion: "看向窗外或房间最远处，放松焦距。", symbolName: "rectangle.on.rectangle"),
                RestStage(title: "呼吸", message: "肩膀自然落下，听见提示音再回到屏幕。", suggestion: "肩膀落下，顺便深呼吸。", symbolName: "wind")
            ]
        }
    }
}

public enum TimeFormatting {
    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let clockFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let clockWithSecondsFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    public static func todayKey(for date: Date = Date()) -> String {
        dayFormatter.string(from: date)
    }

    public static func recentDateKeys(days: Int, endingAt date: Date = Date()) -> [String] {
        guard days > 0 else { return [] }
        let calendar = Calendar.current
        return (0..<days).reversed().compactMap { offset in
            guard let d = calendar.date(byAdding: .day, value: -offset, to: date) else { return nil }
            return dayFormatter.string(from: d)
        }
    }

    public static func formatClockTime(_ date: Date) -> String {
        clockFormatter.string(from: date)
    }

    public static func formatClockTimeWithSeconds(_ date: Date) -> String {
        clockWithSecondsFormatter.string(from: date)
    }

    public static func sanitizeMinuteOfDay(_ minute: Int) -> Int {
        let clamped = minute % (24 * 60)
        return clamped < 0 ? clamped + 24 * 60 : clamped
    }

    public static func currentMinuteOfDay(for date: Date = Date()) -> Int {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
    }

    public static func isWeekend(_ date: Date = Date(), timeZone: TimeZone = .current) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let weekday = calendar.component(.weekday, from: date)
        // Gregorian weekday: 1 = Sunday, 7 = Saturday
        return weekday == 1 || weekday == 7
    }

    public static func formatMinuteOfDay(_ minute: Int) -> String {
        let m = sanitizeMinuteOfDay(minute)
        return String(format: "%02d:%02d", m / 60, m % 60)
    }

    public static func parseMinuteOfDay(_ text: String, fallback: Int) -> Int {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              (0...23).contains(hour),
              (0...59).contains(minute) else {
            return sanitizeMinuteOfDay(fallback)
        }
        return hour * 60 + minute
    }

    public static func dateFromMinuteOfDay(_ minute: Int, reference: Date = Date()) -> Date {
        let m = sanitizeMinuteOfDay(minute)
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: reference)
        comps.hour = m / 60
        comps.minute = m % 60
        comps.second = 0
        return Calendar.current.date(from: comps) ?? reference
    }

    public static func formatDuration(_ interval: TimeInterval) -> String {
        let total = max(0, Int(ceil(interval)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    public static func formatMenuBarShort(_ interval: TimeInterval) -> String {
        let total = max(0, Int(ceil(interval)))
        if total < 60 {
            return "\(total)s"
        }
        if total < 3600 {
            let minutes = Int(ceil(Double(total) / 60.0))
            return "\(minutes)m"
        }
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        return minutes > 0 ? "\(hours)h\(minutes)m" : "\(hours)h"
    }

    public static func formatHumanMinutes(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        if clamped < 60 {
            return "\(clamped) 秒"
        }
        let minutes = Int((Double(clamped) / 60.0).rounded())
        if minutes < 60 {
            return "\(minutes) 分钟"
        }
        let hours = minutes / 60
        let rem = minutes % 60
        return rem > 0 ? "\(hours) 小时 \(rem) 分" : "\(hours) 小时"
    }
}

public enum CheckinEvaluation: Equatable, Sendable {
    case skip
    case markMissedToday(dateKey: String)
    case fireNow(dateKey: String)
}

public enum CheckinSchedule {
    public static func evaluate(
        settings: EyeRestSettings,
        lastFiredDateKey: String?,
        now: Date = Date(),
        timeZone: TimeZone = .current
    ) -> CheckinEvaluation {
        guard settings.checkinEnabled else { return .skip }
        if settings.checkinWeekdaysOnly && TimeFormatting.isWeekend(now, timeZone: timeZone) {
            return .skip
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: now)
        let todayKey = String(
            format: "%04d-%02d-%02d",
            comps.year ?? 1970,
            comps.month ?? 1,
            comps.day ?? 1
        )
        guard lastFiredDateKey != todayKey else { return .skip }

        let currentMinute = (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
        let targetMinute = TimeFormatting.sanitizeMinuteOfDay(settings.checkinMinute)
        if currentMinute < targetMinute {
            return .skip
        }
        if currentMinute > targetMinute {
            return .markMissedToday(dateKey: todayKey)
        }
        return .fireNow(dateKey: todayKey)
    }
}
