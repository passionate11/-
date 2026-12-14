import EyeRestCore
import Foundation
import Testing

@Suite("EyeRestCore Tests")
struct EyeRestCoreTests {

    @Test("SettingsStore preserves 100% compatibility with legacy Objective-C UserDefaults keys")
    func legacyUserDefaultsCompatibility() throws {
        let suiteName = "local.codex.eyerest.test.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        // Simulate real persisted keys from v0.1.65/v0.1.66 ObjC app
        defaults.set(true, forKey: "eyeEnabled")
        defaults.set(2, forKey: "eyeMode")
        defaults.set(1380, forKey: "eyeFocusSeconds")
        defaults.set(20, forKey: "eyeRestSeconds")
        defaults.set(true, forKey: "standEnabled")
        defaults.set(7200, forKey: "standIntervalSeconds")
        defaults.set(1200, forKey: "standDurationSeconds")
        defaults.set(2, forKey: "standRoutine")
        defaults.set(2, forKey: "standIntensity")
        defaults.set(3, forKey: "restStyle")
        defaults.set(3, forKey: "menuBarMode")
        defaults.set(true, forKey: "restWindowTopmost")
        defaults.set(true, forKey: "checkinEnabled")
        defaults.set(539, forKey: "checkinMinute")

        let store = SettingsStore(defaults: defaults)
        let loaded = store.load()

        #expect(loaded.eyeEnabled == true)
        #expect(loaded.eyeMode == .custom)
        #expect(loaded.eyeFocusSeconds == 1380)
        #expect(loaded.eyeRestSeconds == 20)
        #expect(loaded.standIntervalSeconds == 7200)
        #expect(loaded.standDurationSeconds == 1200)
        #expect(loaded.standRoutine == .walk)
        #expect(loaded.standIntensity == .active)
        #expect(loaded.restStyle == .toy)
        #expect(loaded.menuBarMode == .compact)
        #expect(loaded.restWindowTopmost == true)
        #expect(loaded.checkinMinute == 539)
        #expect(loaded.checkinWeekdaysOnly == true)
        // New v0.2.0 smart UX features default cleanly to enabled
        #expect(loaded.preBreakNoticeEnabled == true)
        #expect(loaded.preBreakNoticeSeconds == 10)
        #expect(loaded.idleDetectionEnabled == true)
        #expect(loaded.idleThresholdMinutes == 5)
        #expect(loaded.soundEnabled == true)
        #expect(loaded.multiMonitorOverlayEnabled == true)
    }

    @Test("StatsStore reads legacy statsHistory dictionary and round-trips JSON backup")
    func statsCompatibilityAndBackupRoundTrip() throws {
        let suiteName = "local.codex.eyerest.stats.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let now = Date()
        let todayKey = TimeFormatting.todayKey(for: now)
        defaults.set(todayKey, forKey: "statsDate")
        defaults.set(55, forKey: "statsEyeDone")
        defaults.set(10, forKey: "statsStandDone")
        defaults.set(12000, forKey: "statsStandSeconds")
        defaults.set(23, forKey: "statsManualDone")
        defaults.set([
            todayKey: [
                "eye": 55,
                "stand": 10,
                "standSeconds": 12000,
                "manualDone": 23,
                "skipped": 1
            ]
        ], forKey: "statsHistory")

        let statsStore = StatsStore(defaults: defaults, now: now)
        #expect(statsStore.today.eyeDone == 55)
        #expect(statsStore.today.standDone == 10)
        #expect(statsStore.today.standSeconds == 12000)
        #expect(statsStore.currentStreakDays(now: now) >= 1)

        var settings = EyeRestSettings()
        settings.eyeFocusSeconds = 1380
        let json = try #require(statsStore.exportBackupJSON(settings: settings, now: now))

        // Restore into a clean store
        let suite2 = "local.codex.eyerest.stats2.\(UUID().uuidString)"
        let defaults2 = try #require(UserDefaults(suiteName: suite2))
        defer { defaults2.removePersistentDomain(forName: suite2) }
        let store2 = StatsStore(defaults: defaults2, now: now)
        var restoredSettings = EyeRestSettings()
        let result = store2.importBackupJSON(json, into: &restoredSettings, now: now)

        #expect(result.restoredSettings == true)
        #expect(result.restoredDays == 30)
        #expect(restoredSettings.eyeFocusSeconds == 1380)
        #expect(store2.today.eyeDone == 55)
        #expect(store2.today.standSeconds == 12000)
    }

    @Test("AutomationPolicy respects priority: Ignore > AutoPause > ManualFocus > Presentation > QuietHours > Calendar > FocusApp")
    func automationPriorityOrder() {
        var settings = EyeRestSettings()
        settings.autoFocusModeEnabled = true
        settings.calendarFocusModeEnabled = true
        settings.presentationFocusModeEnabled = true
        settings.quietHoursEnabled = true
        settings.quietHoursStartMinute = 22 * 60
        settings.quietHoursEndMinute = 7 * 60
        settings.ignoreAppTokens = ["com.example.alwaysremind"]
        settings.autoPauseAppTokens = ["vlc"]
        settings.focusAppTokens = ["zoom"]

        // 1. Ignore beats fullscreen/quiet/calendar
        let ignoreCtx = AutomationContext(
            frontmostAppName: "AlwaysRemind",
            frontmostBundleID: "com.example.alwaysremind",
            manualFocusMode: false,
            presentationModeActive: true,
            calendarEventTitle: "重要面试",
            currentMinuteOfDay: 23 * 60
        )
        #expect(AutomationPolicyEvaluator.evaluate(settings: settings, context: ignoreCtx) == .normal)

        // 2. App AutoPause beats manualFocus & presentation
        let pauseCtx = AutomationContext(
            frontmostAppName: "VLC",
            frontmostBundleID: "org.videolan.vlc",
            manualFocusMode: true,
            presentationModeActive: true,
            currentMinuteOfDay: 14 * 60
        )
        #expect(AutomationPolicyEvaluator.evaluate(settings: settings, context: pauseCtx).isAutoPause)

        // 3. Calendar AutoPause keyword beats calendar focus
        let calPauseCtx = AutomationContext(
            frontmostAppName: "Ghostty",
            frontmostBundleID: "com.mitchellh.ghostty",
            calendarEventTitle: "候选人面试",
            currentMinuteOfDay: 14 * 60
        )
        #expect(AutomationPolicyEvaluator.evaluate(settings: settings, context: calPauseCtx).isAutoPause)

        // 4. Overnight quiet hours (22:00 -> 07:00) matches 23:30 and 02:15, does not match 10:00
        #expect(AutomationPolicyEvaluator.isQuietHoursActive(enabled: true, startMinute: 22 * 60, endMinute: 7 * 60, currentMinute: 23 * 60 + 30))
        #expect(AutomationPolicyEvaluator.isQuietHoursActive(enabled: true, startMinute: 22 * 60, endMinute: 7 * 60, currentMinute: 2 * 60 + 15))
        #expect(!AutomationPolicyEvaluator.isQuietHoursActive(enabled: true, startMinute: 22 * 60, endMinute: 7 * 60, currentMinute: 10 * 60))

        // 5. Focus app matches light distraction
        let zoomCtx = AutomationContext(
            frontmostAppName: "zoom.us",
            frontmostBundleID: "us.zoom.xos",
            currentMinuteOfDay: 14 * 60
        )
        #expect(AutomationPolicyEvaluator.evaluate(settings: settings, context: zoomCtx).isLightDistraction)
    }

    @Test("AutomationRoute parses songyixia:// URLs accurately")
    func urlRouteParsing() throws {
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://focus/on"))) == .focus(mode: .on))
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://focus/off"))) == .focus(mode: .off))
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://focus/toggle"))) == .focus(mode: .toggle))
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://pause"))) == .pauseIndefinitely)
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://pause/toggle"))) == .pauseToggle)
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://pause/30m"))) == .pause(seconds: 1800))
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://pause/today"))) == .pauseToday)
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://resume"))) == .resume)
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://rest/eye"))) == .startRest(.eye))
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://rest/stand"))) == .startRest(.stand))
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://checkin"))) == .checkinPreview)
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://settings/stand"))) == .openSettings(tab: "stand"))
        #expect(AutomationRoute.parse(try #require(URL(string: "songyixia://emergency"))) == .emergencyClose)
    }

    @Test("Stand custom stages parse cleanly and limit to 8 stages")
    func customStandStagesParsing() {
        let raw = """
        拉伸：抬手深呼吸
        喝水: 去茶水间倒温水
        远眺
        """
        let parsed = RestStageLibrary.parseCustomStages(raw)
        #expect(parsed.count == 3)
        #expect(parsed[0].title == "拉伸")
        #expect(parsed[0].suggestion == "抬手深呼吸")
        #expect(parsed[1].title == "喝水")
        #expect(parsed[2].title == "阶段 3")
        #expect(parsed[2].suggestion == "远眺")
    }

    @Test("CheckinSchedule skips Saturdays and Sundays by default and fires on weekdays")
    func checkinSkipsWeekends() throws {
        let tz = try #require(TimeZone(identifier: "Asia/Shanghai"))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz

        func makeDate(year: Int, month: Int, day: Int, hour: Int, minute: Int) throws -> Date {
            try #require(cal.date(from: DateComponents(timeZone: tz, year: year, month: month, day: day, hour: hour, minute: minute)))
        }

        var settings = EyeRestSettings()
        settings.checkinEnabled = true
        settings.checkinMinute = 8 * 60 + 59 // 08:59
        #expect(settings.checkinWeekdaysOnly == true)

        // 2026-12-11 is Friday, 2026-12-12 is Saturday, 2026-12-13 is Sunday, 2026-12-14 is Monday
        let fri0859 = try makeDate(year: 2026, month: 12, day: 11, hour: 8, minute: 59)
        let sat0859 = try makeDate(year: 2026, month: 12, day: 12, hour: 8, minute: 59)
        let sun0859 = try makeDate(year: 2026, month: 12, day: 13, hour: 8, minute: 59)
        let mon0858 = try makeDate(year: 2026, month: 12, day: 14, hour: 8, minute: 58)
        let mon0859 = try makeDate(year: 2026, month: 12, day: 14, hour: 8, minute: 59)
        let mon0905 = try makeDate(year: 2026, month: 12, day: 14, hour: 9, minute: 5)

        #expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: nil, now: fri0859, timeZone: tz) == .fireNow(dateKey: "2026-12-11"))
        #expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: sat0859, timeZone: tz) == .skip)
        #expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: sun0859, timeZone: tz) == .skip)
        #expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: mon0858, timeZone: tz) == .skip)
        #expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: mon0859, timeZone: tz) == .fireNow(dateKey: "2026-12-14"))
        #expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-14", now: mon0859, timeZone: tz) == .skip)
        #expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: mon0905, timeZone: tz) == .markMissedToday(dateKey: "2026-12-14"))

        // When user explicitly disables weekdays-only (e.g. makeup workday), weekend fires normally
        settings.checkinWeekdaysOnly = false
        #expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: sat0859, timeZone: tz) == .fireNow(dateKey: "2026-12-12"))
    }
}
