#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCH="${ARCH:-$(uname -m)}"
TARGET="${ARCH}-apple-macosx13.0"
BUILD_DIR="$ROOT_DIR/.build/test-core"
mkdir -p "$BUILD_DIR"

# Bash 3.2 with nounset treats an empty array as unset. Expand it only when populated.
VFS_FLAGS=()
CLT_SWIFT_INC="/Library/Developer/CommandLineTools/usr/include/swift"
if [[ -f "$CLT_SWIFT_INC/module.modulemap" && -f "$CLT_SWIFT_INC/bridging.modulemap" ]]; then
  mkdir -p "$ROOT_DIR/.build/vfs"
  : > "$ROOT_DIR/.build/vfs/empty.modulemap"
  cat > "$ROOT_DIR/.build/vfs/overlay.yaml" <<YAML
version: 0
roots:
  - name: "$CLT_SWIFT_INC"
    type: directory
    contents:
      - name: "module.modulemap"
        type: file
        external-contents: "$ROOT_DIR/.build/vfs/empty.modulemap"
YAML
  VFS_FLAGS=(
    -vfsoverlay "$ROOT_DIR/.build/vfs/overlay.yaml"
    -Xcc -ivfsoverlay -Xcc "$ROOT_DIR/.build/vfs/overlay.yaml"
  )
fi

swiftc \
  -parse-as-library \
  -emit-module \
  -emit-object \
  -whole-module-optimization \
  -module-name EyeRestCore \
  -swift-version 6 \
  -target "$TARGET" \
  ${VFS_FLAGS[@]+"${VFS_FLAGS[@]}"} \
  "$ROOT_DIR"/Sources/EyeRestCore/*.swift \
  -o "$BUILD_DIR/EyeRestCore.o" \
  -emit-module-path "$BUILD_DIR/EyeRestCore.swiftmodule"

ar rcs "$BUILD_DIR/libEyeRestCore.a" "$BUILD_DIR/EyeRestCore.o"

cat > "$BUILD_DIR/run_tests.swift" <<'SWIFT'
import CoreGraphics
import EyeRestCore
import Foundation

var passed = 0
var failed = 0

@MainActor
func expect(_ condition: Bool, _ message: String, file: String = #file, line: Int = #line) {
    if condition {
        passed += 1
    } else {
        failed += 1
        fputs("FAIL [\(file):\(line)]: \(message)\n", stderr)
    }
}

// 1. Legacy UserDefaults compatibility
do {
    let suite = "local.codex.eyerest.selftest.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }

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

    expect(loaded.eyeMode == .custom, "eyeMode should load custom (2)")
    expect(loaded.eyeFocusSeconds == 1380, "eyeFocusSeconds should be 1380")
    expect(loaded.standRoutine == .walk, "standRoutine should be walk (2)")
    expect(loaded.standIntensity == .active, "standIntensity should be active (2)")
    expect(loaded.restStyle == .toy, "restStyle should be toy (3)")
    expect(loaded.menuBarMode == .compact, "menuBarMode should be compact (3)")
    expect(loaded.checkinMinute == 539, "checkinMinute should be 539")
    expect(loaded.checkinWeekdaysOnly == true, "checkinWeekdaysOnly defaults true")
    expect(loaded.preBreakNoticeEnabled == true, "new preBreakNoticeEnabled defaults true")
    expect(loaded.idleDetectionEnabled == true, "new idleDetectionEnabled defaults true")
    expect(loaded.soundEnabled == true, "new soundEnabled defaults true")
    expect(loaded.multiMonitorOverlayEnabled == true, "new multiMonitorOverlayEnabled defaults true")
    expect(loaded.eyeExerciseEnabled == true, "eyeExerciseEnabled defaults true")
    expect(loaded.eyeExerciseTimes == [660, 960], "eyeExerciseTimes defaults to 11:00 and 16:00")
    expect(loaded.eyeExerciseDurationSeconds == 300, "eyeExerciseDurationSeconds defaults to 5 min")
}

// 2. StatsStore legacy compat + JSON backup roundtrip + CSV export
do {
    let suite = "local.codex.eyerest.stats.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }

    let now = Date()
    let todayKey = TimeFormatting.todayKey(for: now)
    defaults.set(todayKey, forKey: "statsDate")
    defaults.set(55, forKey: "statsEyeDone")
    defaults.set(10, forKey: "statsStandDone")
    defaults.set(12000, forKey: "statsStandSeconds")
    defaults.set([
        todayKey: ["eye": 55, "stand": 10, "standSeconds": 12000, "skipped": 2]
    ], forKey: "statsHistory")

    let statsStore = StatsStore(defaults: defaults, now: now)
    expect(statsStore.today.eyeDone == 55, "today eyeDone should be 55")
    expect(statsStore.today.standDone == 10, "today standDone should be 10")
    expect(statsStore.today.standSeconds == 12000, "today standSeconds should be 12000")
    expect(statsStore.currentStreakDays(now: now) >= 1, "streak should be >= 1")

    var settings = EyeRestSettings()
    settings.eyeFocusSeconds = 1380
    let json = statsStore.exportBackupJSON(settings: settings, now: now)
    expect(json != nil, "exportBackupJSON should succeed")

    let suite2 = "local.codex.eyerest.stats2.\(UUID().uuidString)"
    let defaults2 = UserDefaults(suiteName: suite2)!
    defer { defaults2.removePersistentDomain(forName: suite2) }
    let store2 = StatsStore(defaults: defaults2, now: now)
    var restored = EyeRestSettings()
    let result = store2.importBackupJSON(json!, into: &restored, now: now)
    expect(result.restoredSettings == true, "restoredSettings should be true")
    expect(result.restoredDays == 30, "restoredDays should be 30")
    expect(restored.eyeFocusSeconds == 1380, "restored eyeFocusSeconds should match")
    expect(store2.today.eyeDone == 55, "restored today eyeDone should be 55")

    let csv = statsStore.exportCSV(now: now)
    expect(csv.contains("\(todayKey),55,10,200,"), "CSV export should include today's row")
}

// 3. Automation priority order
do {
    var settings = EyeRestSettings()
    settings.autoFocusModeEnabled = true
    settings.calendarFocusModeEnabled = true
    settings.presentationFocusModeEnabled = true
    settings.quietHoursEnabled = true
    settings.quietHoursStartMinute = 22 * 60
    settings.quietHoursEndMinute = 7 * 60
    settings.ignoreAppTokens = ["com.example.ignore"]
    settings.autoPauseAppTokens = ["vlc"]
    settings.focusAppTokens = ["zoom"]

    let ignoreDecision = AutomationPolicyEvaluator.evaluate(
        settings: settings,
        context: AutomationContext(
            frontmostAppName: "Ignore",
            frontmostBundleID: "com.example.ignore",
            presentationModeActive: true,
            calendarEventTitle: "面试",
            currentMinuteOfDay: 23 * 60
        )
    )
    expect(ignoreDecision == .normal, "ignore app should beat presentation/calendar/quietHours")

    let pauseDecision = AutomationPolicyEvaluator.evaluate(
        settings: settings,
        context: AutomationContext(
            frontmostAppName: "VLC",
            frontmostBundleID: "org.videolan.vlc",
            manualFocusMode: true,
            currentMinuteOfDay: 14 * 60
        )
    )
    expect(pauseDecision.isAutoPause, "autoPause app should beat manualFocus")

    let calPauseDecision = AutomationPolicyEvaluator.evaluate(
        settings: settings,
        context: AutomationContext(
            frontmostAppName: "Ghostty",
            calendarEventTitle: "候选人面试",
            currentMinuteOfDay: 14 * 60
        )
    )
    expect(calPauseDecision.isAutoPause, "calendar auto-pause keyword should trigger autoPause")

    expect(AutomationPolicyEvaluator.isQuietHoursActive(enabled: true, startMinute: 22*60, endMinute: 7*60, currentMinute: 23*60+30), "overnight quiet hours 23:30")
    expect(AutomationPolicyEvaluator.isQuietHoursActive(enabled: true, startMinute: 22*60, endMinute: 7*60, currentMinute: 2*60), "overnight quiet hours 02:00")
    expect(!AutomationPolicyEvaluator.isQuietHoursActive(enabled: true, startMinute: 22*60, endMinute: 7*60, currentMinute: 12*60), "midday not quiet")
}

// 4. URL route parsing
do {
    expect(AutomationRoute.parse(URL(string: "songyixia://focus/on")!) == .focus(mode: .on), "focus/on")
    expect(AutomationRoute.parse(URL(string: "songyixia://pause")!) == .pauseIndefinitely, "pause indefinitely")
    expect(AutomationRoute.parse(URL(string: "songyixia://pause/toggle")!) == .pauseToggle, "pause/toggle")
    expect(AutomationRoute.parse(URL(string: "songyixia://pause/30m")!) == .pause(seconds: 1800), "pause/30m")
    expect(AutomationRoute.parse(URL(string: "songyixia://rest/stand")!) == .startRest(.stand), "rest/stand")
    expect(AutomationRoute.parse(URL(string: "songyixia://exercise")!) == .startRest(.eyeExercise), "exercise")
    expect(AutomationRoute.parse(URL(string: "songyixia://checkin")!) == .checkinPreview, "checkin")
    expect(AutomationRoute.parse(URL(string: "songyixia://settings/eye")!) == .openSettings(tab: "eye"), "settings/eye")
    expect(AutomationRoute.parse(URL(string: "songyixia://emergency")!) == .emergencyClose, "emergency")
}

// 5. Custom stand stages + HID idle check
do {
    let stages = RestStageLibrary.parseCustomStages("拉伸：抬手\n喝水: 倒温水\n远眺")
    expect(stages.count == 3 && stages[0].title == "拉伸" && stages[2].title == "阶段 3", "custom stages parse")

    let exerciseStages = RestStageLibrary.stages(for: .eyeExercise, settings: EyeRestSettings())
    expect(exerciseStages.count == 4 && exerciseStages[0].title == "攒竹穴", "eyeExercise has 4 authentic stages")

    let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
    expect(idle >= 0 && idle.isFinite, "CGEventSource HID idle time should be valid non-negative number (got \(idle))")
}

// 6. CheckinSchedule skips Saturday & Sunday by default
do {
    let tz = TimeZone(identifier: "Asia/Shanghai")!
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = tz
    func d(_ y: Int, _ m: Int, _ day: Int, _ h: Int, _ min: Int) -> Date {
        cal.date(from: DateComponents(timeZone: tz, year: y, month: m, day: day, hour: h, minute: min))!
    }

    var settings = EyeRestSettings()
    settings.checkinEnabled = true
    settings.checkinMinute = 8 * 60 + 59

    // 2026-12-11 Fri, 2026-12-12 Sat, 2026-12-13 Sun, 2026-12-14 Mon
    expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: nil, now: d(2026, 12, 11, 8, 59), timeZone: tz) == .fireNow(dateKey: "2026-12-11"), "Friday 08:59 fires")
    expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: d(2026, 12, 12, 8, 59), timeZone: tz) == .skip, "Saturday 08:59 skipped")
    expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: d(2026, 12, 13, 8, 59), timeZone: tz) == .skip, "Sunday 08:59 skipped")
    expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: d(2026, 12, 14, 8, 58), timeZone: tz) == .skip, "Monday 08:58 waits")
    expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: d(2026, 12, 14, 8, 59), timeZone: tz) == .fireNow(dateKey: "2026-12-14"), "Monday 08:59 fires")
    expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-14", now: d(2026, 12, 14, 8, 59), timeZone: tz) == .skip, "Monday already fired skipped")
    expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: d(2026, 12, 14, 9, 5), timeZone: tz) == .markMissedToday(dateKey: "2026-12-14"), "Monday missed marks handled")

    settings.checkinWeekdaysOnly = false
    expect(CheckinSchedule.evaluate(settings: settings, lastFiredDateKey: "2026-12-11", now: d(2026, 12, 12, 8, 59), timeZone: tz) == .fireNow(dateKey: "2026-12-12"), "Saturday fires when weekdaysOnly disabled")
}

print("EyeRestCore tests: \(passed) passed, \(failed) failed")
exit(failed == 0 ? 0 : 1)
SWIFT

swiftc \
  -swift-version 6 \
  -target "$TARGET" \
  ${VFS_FLAGS[@]+"${VFS_FLAGS[@]}"} \
  -I "$BUILD_DIR" \
  -L "$BUILD_DIR" \
  -lEyeRestCore \
  -framework AppKit \
  -framework SwiftUI \
  -framework CoreGraphics \
  "$BUILD_DIR/run_tests.swift" \
  -o "$BUILD_DIR/run_tests"

"$BUILD_DIR/run_tests"
