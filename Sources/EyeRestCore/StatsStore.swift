import Foundation

public struct DailyStats: Equatable, Sendable {
    public var dateKey: String
    public var eyeDone: Int
    public var standDone: Int
    public var standSeconds: Int
    public var snoozed: Int
    public var skipped: Int
    public var manualDone: Int
    public var notificationOnly: Int
    public var autoPauseSessions: Int
    public var autoPauseSeconds: Int

    public var totalDone: Int { eyeDone + standDone }

    public init(
        dateKey: String,
        eyeDone: Int = 0,
        standDone: Int = 0,
        standSeconds: Int = 0,
        snoozed: Int = 0,
        skipped: Int = 0,
        manualDone: Int = 0,
        notificationOnly: Int = 0,
        autoPauseSessions: Int = 0,
        autoPauseSeconds: Int = 0
    ) {
        self.dateKey = dateKey
        self.eyeDone = eyeDone
        self.standDone = standDone
        self.standSeconds = standSeconds
        self.snoozed = snoozed
        self.skipped = skipped
        self.manualDone = manualDone
        self.notificationOnly = notificationOnly
        self.autoPauseSessions = autoPauseSessions
        self.autoPauseSeconds = autoPauseSeconds
    }

    public func toStorageDictionary() -> [String: Int] {
        [
            "eye": eyeDone,
            "stand": standDone,
            "standSeconds": standSeconds,
            "snoozed": snoozed,
            "skipped": skipped,
            "manualDone": manualDone,
            "notificationOnly": notificationOnly,
            "autoPauseSessions": autoPauseSessions,
            "autoPauseSeconds": autoPauseSeconds
        ]
    }

    public func toBackupDictionary() -> [String: Any] {
        [
            "date": dateKey,
            "eyeDone": eyeDone,
            "standDone": standDone,
            "standSeconds": standSeconds,
            "snoozed": snoozed,
            "skipped": skipped,
            "manualDone": manualDone,
            "notificationOnly": notificationOnly,
            "autoPauseSessions": autoPauseSessions,
            "autoPauseSeconds": autoPauseSeconds,
            "totalDone": totalDone
        ]
    }

    public static func fromStorageDictionary(_ dict: [String: Any], dateKey: String) -> DailyStats {
        DailyStats(
            dateKey: dateKey,
            eyeDone: intValue(dict["eye"] ?? dict["eyeDone"]),
            standDone: intValue(dict["stand"] ?? dict["standDone"]),
            standSeconds: intValue(dict["standSeconds"]),
            snoozed: intValue(dict["snoozed"]),
            skipped: intValue(dict["skipped"]),
            manualDone: intValue(dict["manualDone"]),
            notificationOnly: intValue(dict["notificationOnly"]),
            autoPauseSessions: intValue(dict["autoPauseSessions"]),
            autoPauseSeconds: intValue(dict["autoPauseSeconds"])
        )
    }

    private static func intValue(_ any: Any?) -> Int {
        if let n = any as? Int { return n }
        if let n = any as? NSNumber { return n.intValue }
        return 0
    }
}

public enum StatsKeys {
    public static let date = "statsDate"
    public static let eyeDone = "statsEyeDone"
    public static let standDone = "statsStandDone"
    public static let standSeconds = "statsStandSeconds"
    public static let snoozed = "statsSnoozed"
    public static let skipped = "statsSkipped"
    public static let manualDone = "statsManualDone"
    public static let notificationOnly = "statsNotificationOnly"
    public static let autoPauseSessions = "statsAutoPauseSessions"
    public static let autoPauseSeconds = "statsAutoPauseSeconds"
    public static let history = "statsHistory"
}

public final class StatsStore {
    private let defaults: UserDefaults
    public private(set) var today: DailyStats
    public private(set) var history: [String: DailyStats] = [:]

    public init(defaults: UserDefaults = .standard, now: Date = Date()) {
        self.defaults = defaults
        self.today = DailyStats(dateKey: TimeFormatting.todayKey(for: now))
        reload(now: now)
    }

    public func reload(now: Date = Date()) {
        let todayKey = TimeFormatting.todayKey(for: now)
        var loadedHistory: [String: DailyStats] = [:]
        if let rawHistory = defaults.dictionary(forKey: StatsKeys.history) {
            for (dateKey, value) in rawHistory {
                if let entry = value as? [String: Any] {
                    loadedHistory[dateKey] = DailyStats.fromStorageDictionary(entry, dateKey: dateKey)
                }
            }
        }

        let savedDate = defaults.string(forKey: StatsKeys.date)
        if savedDate == todayKey {
            today = DailyStats(
                dateKey: todayKey,
                eyeDone: defaults.integer(forKey: StatsKeys.eyeDone),
                standDone: defaults.integer(forKey: StatsKeys.standDone),
                standSeconds: defaults.integer(forKey: StatsKeys.standSeconds),
                snoozed: defaults.integer(forKey: StatsKeys.snoozed),
                skipped: defaults.integer(forKey: StatsKeys.skipped),
                manualDone: defaults.integer(forKey: StatsKeys.manualDone),
                notificationOnly: defaults.integer(forKey: StatsKeys.notificationOnly),
                autoPauseSessions: defaults.integer(forKey: StatsKeys.autoPauseSessions),
                autoPauseSeconds: defaults.integer(forKey: StatsKeys.autoPauseSeconds)
            )
        } else if let existing = loadedHistory[todayKey] {
            today = existing
        } else {
            today = DailyStats(dateKey: todayKey)
        }

        loadedHistory[todayKey] = today
        history = loadedHistory
    }

    @discardableResult
    public func rolloverIfNeeded(now: Date = Date()) -> Bool {
        let currentKey = TimeFormatting.todayKey(for: now)
        guard today.dateKey != currentKey else { return false }
        save(now: now)
        today = history[currentKey] ?? DailyStats(dateKey: currentKey)
        history[currentKey] = today
        save(now: now)
        return true
    }

    public func mutateToday(persist: Bool = true, now: Date = Date(), _ block: (inout DailyStats) -> Void) {
        _ = rolloverIfNeeded(now: now)
        block(&today)
        history[today.dateKey] = today
        if persist {
            save(now: now)
        }
    }

    public func save(now: Date = Date()) {
        defaults.set(today.dateKey, forKey: StatsKeys.date)
        defaults.set(today.eyeDone, forKey: StatsKeys.eyeDone)
        defaults.set(today.standDone, forKey: StatsKeys.standDone)
        defaults.set(today.standSeconds, forKey: StatsKeys.standSeconds)
        defaults.set(today.snoozed, forKey: StatsKeys.snoozed)
        defaults.set(today.skipped, forKey: StatsKeys.skipped)
        defaults.set(today.manualDone, forKey: StatsKeys.manualDone)
        defaults.set(today.notificationOnly, forKey: StatsKeys.notificationOnly)
        defaults.set(today.autoPauseSessions, forKey: StatsKeys.autoPauseSessions)
        defaults.set(today.autoPauseSeconds, forKey: StatsKeys.autoPauseSeconds)

        let recentSet = Set(TimeFormatting.recentDateKeys(days: 30, endingAt: now))
        var persistedHistory: [String: [String: Int]] = [:]
        for (dateKey, entry) in history where recentSet.contains(dateKey) {
            persistedHistory[dateKey] = entry.toStorageDictionary()
        }
        persistedHistory[today.dateKey] = today.toStorageDictionary()
        defaults.set(persistedHistory, forKey: StatsKeys.history)
    }

    public func recentEntries(days: Int, now: Date = Date()) -> [DailyStats] {
        TimeFormatting.recentDateKeys(days: days, endingAt: now).map { key in
            if key == today.dateKey { return today }
            return history[key] ?? DailyStats(dateKey: key)
        }
    }

    public func currentStreakDays(now: Date = Date()) -> Int {
        let entries = recentEntries(days: 30, now: now).reversed()
        var streak = 0
        for (index, entry) in entries.enumerated() {
            if entry.totalDone > 0 {
                streak += 1
            } else if index == 0 {
                // Allow streak to continue through yesterday if today hasn't started yet
                continue
            } else {
                break
            }
        }
        return streak
    }

    public func digestText() -> String {
        var parts = [
            "今天护眼 \(today.eyeDone) 次",
            "起身 \(today.standDone) 次"
        ]
        if today.standSeconds > 0 {
            parts.append("活动 \(TimeFormatting.formatHumanMinutes(today.standSeconds))")
        }
        if today.skipped > 0 {
            parts.append("跳过 \(today.skipped) 次")
        }
        return parts.joined(separator: " · ")
    }

    public func exportCSV(now: Date = Date()) -> String {
        var lines = ["date,eye_done,stand_done,stand_minutes,snoozed,skipped,manual_done,notification_only,auto_pause_sessions,auto_pause_minutes,total_done"]
        for entry in recentEntries(days: 30, now: now) {
            let standMin = Int((Double(entry.standSeconds) / 60.0).rounded())
            let pauseMin = Int((Double(entry.autoPauseSeconds) / 60.0).rounded())
            lines.append("\(entry.dateKey),\(entry.eyeDone),\(entry.standDone),\(standMin),\(entry.snoozed),\(entry.skipped),\(entry.manualDone),\(entry.notificationOnly),\(entry.autoPauseSessions),\(pauseMin),\(entry.totalDone)")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    public func exportBackupJSON(settings: EyeRestSettings, now: Date = Date()) -> Data? {
        let entries = recentEntries(days: 30, now: now).map { $0.toBackupDictionary() }
        let payload: [String: Any] = [
            "app": Brand.name,
            "schemaVersion": 1,
            "exportedAt": ISO8601DateFormatter().string(from: now),
            "settings": settings.toBackupDictionary(),
            "stats": [
                "rangeDays": 30,
                "entries": entries
            ]
        ]
        return try? JSONSerialization.data(withJSONObject: payload, options: [.prettyPrinted, .sortedKeys])
    }

    public func importBackupJSON(_ data: Data, into settings: inout EyeRestSettings, now: Date = Date()) -> (restoredSettings: Bool, restoredDays: Int) {
        guard let obj = try? JSONSerialization.jsonObject(with: data),
              let payload = obj as? [String: Any] else {
            return (false, 0)
        }

        var restoredSettings = false
        if let settingsDict = payload["settings"] as? [String: Any] {
            settings.applyBackupDictionary(settingsDict)
            restoredSettings = true
        }

        var restoredDays = 0
        if let statsDict = payload["stats"] as? [String: Any],
           let rawEntries = statsDict["entries"] as? [[String: Any]] {
            let validDates = Set(TimeFormatting.recentDateKeys(days: 30, endingAt: now))
            for item in rawEntries {
                guard let dateKey = item["date"] as? String, validDates.contains(dateKey) else { continue }
                let entry = DailyStats.fromStorageDictionary(item, dateKey: dateKey)
                history[dateKey] = entry
                if dateKey == today.dateKey {
                    today = entry
                }
                restoredDays += 1
            }
            if restoredDays > 0 {
                save(now: now)
            }
        }

        return (restoredSettings, restoredDays)
    }
}
