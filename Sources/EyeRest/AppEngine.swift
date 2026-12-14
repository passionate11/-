import AppKit
import CoreGraphics
import EventKit
import EyeRestCore
import Foundation
import ServiceManagement
import UserNotifications

public struct ActiveRestSession: Equatable {
    public let kind: ReminderKind
    public let startedAt: Date
    public var endsAt: Date
    public var totalDuration: TimeInterval
    public var overlayYielded: Bool = false

    public func remaining(at now: Date = Date()) -> TimeInterval {
        max(0, endsAt.timeIntervalSince(now))
    }

    public func progress(at now: Date = Date()) -> Double {
        guard totalDuration > 0 else { return 0 }
        return min(1, max(0, remaining(at: now) / totalDuration))
    }
}

public struct PreBreakNoticeState: Equatable {
    public let kind: ReminderKind
    public let dueAt: Date
    public let totalNoticeSeconds: Int
    public let restDurationSeconds: Int

    public func remainingSeconds(at now: Date = Date()) -> Int {
        max(0, Int(ceil(dueAt.timeIntervalSince(now))))
    }
}

public enum SettingsTab: String, CaseIterable, Identifiable {
    case overview
    case eye
    case stand
    case display
    case automation
    case stats

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .overview: "今日概览"
        case .eye: "眼睛休息"
        case .stand: "站立提醒"
        case .display: "外观与提醒"
        case .automation: "智能免打扰"
        case .stats: "休息统计"
        }
    }

    public var symbolName: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .eye: "eye"
        case .stand: "figure.stand"
        case .display: "sparkles"
        case .automation: "wand.and.stars"
        case .stats: "chart.bar"
        }
    }

    public static func fromRouteToken(_ token: String?) -> SettingsTab {
        switch token?.lowercased() {
        case "eye": .eye
        case "stand": .stand
        case "display", "style", "alert", "reminder": .display
        case "automation", "focus": .automation
        case "stats", "statistics": .stats
        default: .overview
        }
    }
}

@MainActor
public final class AppEngine: ObservableObject {
    public let settingsStore: SettingsStore
    public let statsStore: StatsStore
    public let calendarMonitor = CalendarMonitor()

    @Published public var settings: EyeRestSettings
    @Published public var now: Date = Date()
    private var internalNow: Date = Date()
    @Published public var selectedSettingsTab: SettingsTab = .overview

    // Timers
    @Published public var eyeDueAt: Date?
    @Published public var standDueAt: Date?
    @Published public var activeRest: ActiveRestSession?
    @Published public var preBreakNotice: PreBreakNoticeState?

    // Pause / Idle / Focus
    @Published public var isPaused: Bool = false
    @Published public var pausedUntil: Date?
    @Published public var isIdle: Bool = false
    @Published public var manualFocusMode: Bool = false
    @Published public var automationDecision: AutomationDecision = .normal

    // Context
    @Published public var frontmostAppName: String?
    @Published public var frontmostBundleID: String?
    @Published public var lastExternalAppName: String?
    @Published public var lastExternalBundleID: String?
    @Published public var currentCalendarEventTitle: String?
    @Published public var lastAutomationActionText: String?
    @Published public var lastAutomationActionAt: Date?

    // Stats snapshot (published for SwiftUI reactivity)
    @Published public var todayStats: DailyStats
    @Published public var recentHistory: [DailyStats] = []
    @Published public var streakDays: Int = 0

    // Checkin, Eye Exercise & recent stand feedback
    @Published public var checkinLastFiredDateKey: String?
    @Published public var isCheckinOverlayActive: Bool = false
    @Published public var eyeExerciseSnoozedUntil: Date?
    @Published public var lastStandCompletedAt: Date?
    @Published public var lastStandCompletionLabel: String?

    // Update / Feedback banner
    @Published public var updateStatusMessage: String?
    @Published public var launchAtLoginError: String?

    // Callbacks wired by AppDelegate / OverlayCoordinator
    public var hasVisibleSwiftUI: (() -> Bool)?
    public var onStatusNeedsUpdate: (() -> Void)?
    public var onRestOverlaySync: ((ActiveRestSession?, EyeRestSettings) -> Void)?
    public var onPreBreakSync: ((PreBreakNoticeState?, EyeRestSettings) -> Void)?
    public var onPresentCheckinOverlay: (() -> Void)?
    public var onDismissCheckinOverlay: (() -> Void)?
    public var onOpenSettings: ((SettingsTab) -> Void)?
    public var onRequestImportBackup: (() -> Void)?

    // Internal tracking
    private var tickTimer: Timer?
    private var lastTickAt: Date = Date()
    private var isStarted = false
    private var pauseStartedAt: Date?
    private var idleEnteredAt: Date?
    private var idleSavedStandRemaining: TimeInterval?
    private var suspendedAt: Date?
    private var dismissedPreBreakDueAt: [ReminderKind: Date] = [:]
    private var wasAutoPaused = false
    private var unsavedAutoPauseSeconds = 0
    private var eyeExerciseFiredDateKey: String?
    private var eyeExerciseFiredMinutes: Set<Int> = []
    private var lastEyeExerciseStageIndex: Int = -1
    private var observers: [NSObjectProtocol] = []

    public init(defaults: UserDefaults = .standard) {
        self.settingsStore = SettingsStore(defaults: defaults)
        self.statsStore = StatsStore(defaults: defaults)
        let loaded = settingsStore.load()
        self.settings = loaded
        self.todayStats = statsStore.today
        self.recentHistory = statsStore.recentEntries(days: 30)
        self.streakDays = statsStore.currentStreakDays()

        self.checkinLastFiredDateKey = defaults.string(forKey: SettingsKeys.checkinLastFiredDate)
        self.eyeExerciseFiredDateKey = defaults.string(forKey: SettingsKeys.eyeExerciseFiredDate)
        if self.eyeExerciseFiredDateKey == TimeFormatting.todayKey(),
           let savedMinutes = defaults.array(forKey: SettingsKeys.eyeExerciseFiredMinutes) as? [Int] {
            self.eyeExerciseFiredMinutes = Set(savedMinutes)
        }
        self.lastAutomationActionText = defaults.string(forKey: SettingsKeys.lastAutomationActionText)
        self.lastAutomationActionAt = defaults.object(forKey: SettingsKeys.lastAutomationActionAt) as? Date
    }

    public func start() {
        isStarted = true
        lastTickAt = Date()
        resetAllTimers()
        refreshAutomationState(forceCalendar: true)
        installSystemObservers()
        syncUI()
        rescheduleTick()
    }

    public func stopAndFlush() {
        isStarted = false
        tickTimer?.invalidate()
        tickTimer = nil
        flushUnsavedAutoPauseSeconds()
        for token in observers {
            NSWorkspace.shared.notificationCenter.removeObserver(token)
            NotificationCenter.default.removeObserver(token)
        }
        observers.removeAll()
    }

    public func rescheduleTick() {
        tickTimer?.invalidate()
        tickTimer = nil
        guard isStarted else { return }
        let current = Date()
        let uiVisible = hasVisibleSwiftUI?() ?? false
        let (interval, tol) = desiredTickInterval(now: current, uiVisible: uiVisible)
        let timer = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        timer.tolerance = tol
        RunLoop.main.add(timer, forMode: .common)
        self.tickTimer = timer
    }

    private func desiredTickInterval(now: Date, uiVisible: Bool) -> (TimeInterval, TimeInterval) {
        if uiVisible || activeRest != nil || preBreakNotice != nil {
            return (1.0, 0.15)
        }
        // Modes that render MM:SS seconds in the menu bar need 1s ticks when actively counting down
        let showsSecondsInMenuBar = (settings.menuBarMode == .both || settings.menuBarMode == .eye || settings.menuBarMode == .stand)
        if isPaused {
            if let until = pausedUntil {
                if until.timeIntervalSince(now) <= 30 {
                    return (1.0, 0.2)
                }
                return (15.0, 3.0)
            }
            return (60.0, 10.0)
        }
        if isIdle {
            return (5.0, 1.0)
        }
        if showsSecondsInMenuBar && !automationDecision.isAutoPause {
            return (1.0, 0.2)
        }
        // Stay at 1s precision when approaching pre-break notice or rest trigger
        let nearThreshold = TimeInterval(max(65, settings.preBreakNoticeSeconds + 15))
        let dueDates = [
            settings.eyeEnabled ? eyeDueAt : nil,
            settings.standEnabled ? standDueAt : nil,
            eyeExerciseSnoozedUntil
        ].compactMap { $0 }
        if dueDates.contains(where: { $0.timeIntervalSince(now) <= nearThreshold }) {
            return (1.0, 0.15)
        }
        // Otherwise coalesce wakeups cleanly to 5s (5x fewer CPU wakeups in smart/compact mode!)
        return (5.0, 1.0)
    }

    // MARK: - Settings Mutation (Live Apply)

    public func updateSettings(resetTimers: Bool = false, _ mutate: (inout EyeRestSettings) -> Void) {
        let old = settings
        var updated = settings
        mutate(&updated)
        updated.clamp()
        guard updated != old else { return }

        settings = updated
        settingsStore.save(updated)

        if old.launchAtLogin != updated.launchAtLogin {
            applyLaunchAtLogin(updated.launchAtLogin)
        }
        if old.calendarFocusModeEnabled != updated.calendarFocusModeEnabled && updated.calendarFocusModeEnabled {
            calendarMonitor.requestAccessIfNeeded { [weak self] _ in
                self?.refreshAutomationState(forceCalendar: true)
                self?.syncUI()
            }
        }

        if resetTimers {
            resetAllTimers()
        } else {
            if !old.eyeEnabled && updated.eyeEnabled {
                resetEyeTimer()
            } else if old.eyeEnabled && !updated.eyeEnabled {
                eyeDueAt = nil
                if activeRest?.kind == .eye { endActiveRestWithoutRecording() }
            } else if old.eyeFocusSeconds != updated.eyeFocusSeconds, activeRest?.kind != .eye {
                resetEyeTimer()
            }

            if !old.standEnabled && updated.standEnabled {
                resetStandTimer()
            } else if old.standEnabled && !updated.standEnabled {
                standDueAt = nil
                if activeRest?.kind == .stand { endActiveRestWithoutRecording() }
            } else if old.standIntervalSeconds != updated.standIntervalSeconds, activeRest?.kind != .stand {
                resetStandTimer()
            }
        }

        refreshAutomationState(forceCalendar: false)
        syncUI()
    }

    public func applyQuickProfile(_ profile: String) {
        updateSettings(resetTimers: true) { s in
            s.applyQuickProfile(profile)
            s.quickSetupSeen = true
        }
    }

    public func applyQuickRhythm(_ token: String) {
        switch token.lowercased() {
        case "202020", "20-20-20":
            updateSettings { s in
                s.eyeEnabled = true
                s.applyEyePreset(.rule202020)
            }
            resetEyeTimer()
        case "pomodoro":
            updateSettings { s in
                s.eyeEnabled = true
                s.applyEyePreset(.pomodoro)
            }
            resetEyeTimer()
        case "debug":
            updateSettings { s in
                s.eyeEnabled = true
                s.eyeMode = .custom
                s.eyeFocusSeconds = 10
                s.eyeRestSeconds = 10
            }
            resetEyeTimer()
        default:
            break
        }
        syncUI()
    }

    public func syncNowForUI() {
        let current = Date()
        internalNow = current
        now = current
        rescheduleTick()
    }

    // MARK: - Core Tick Loop

    private func tick() {
        let current = Date()
        let dt = min(30.0, max(0.0, current.timeIntervalSince(lastTickAt)))
        lastTickAt = current
        internalNow = current
        let uiVisible = hasVisibleSwiftUI?() ?? false
        if uiVisible {
            now = current
        }

        if statsStore.rolloverIfNeeded(now: current) {
            refreshPublishedStats()
        }

        if isPaused, let until = pausedUntil, until <= current {
            resumeFromPause()
        }

        refreshAutomationState(forceCalendar: false, now: current)
        evaluateIdleState(now: current)

        if !isPaused && !isIdle {
            if automationDecision.isAutoPause {
                shiftAllDates(by: dt)
                let deltaSec = max(1, Int(dt.rounded()))
                unsavedAutoPauseSeconds += deltaSec
                statsStore.mutateToday(persist: false, now: current) { $0.autoPauseSeconds += deltaSec }
                if uiVisible {
                    todayStats = statsStore.today
                }
                if unsavedAutoPauseSeconds >= 30 {
                    flushUnsavedAutoPauseSeconds()
                }
                if activeRest != nil {
                    onRestOverlaySync?(nil, settings)
                }
                if preBreakNotice != nil {
                    preBreakNotice = nil
                    onPreBreakSync?(nil, settings)
                }
            } else {
                evaluateReminders(now: current)
                evaluateEyeExercise(now: current)
                evaluatePreBreakNotice(now: current)
            }
        } else if isIdle {
            shiftDueDatesOnly(by: dt)
        } else if isPaused {
            skipScheduledEyeExerciseWhilePaused(now: current)
        }

        evaluateCheckin(now: current)
        syncUI()
        rescheduleTick()
    }

    // MARK: - Idle Detection

    private func currentHIDIdleSeconds() -> TimeInterval {
        let anyEvent = CGEventType(rawValue: ~0)!
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyEvent)
    }

    private func evaluateIdleState(now: Date) {
        guard settings.idleDetectionEnabled else {
            if isIdle {
                isIdle = false
                idleEnteredAt = nil
                idleSavedStandRemaining = nil
            }
            return
        }

        // Never pause an active rest due to idle — the user is supposed to be away from keyboard!
        if isPaused || activeRest != nil || automationDecision.isAutoPause {
            return
        }

        let idleSeconds = currentHIDIdleSeconds()
        let threshold = TimeInterval(settings.idleThresholdMinutes * 60)

        if !isIdle && idleSeconds >= threshold {
            isIdle = true
            idleEnteredAt = now.addingTimeInterval(-idleSeconds)
            idleSavedStandRemaining = standDueAt.map { max(0, $0.timeIntervalSince(now)) }
            dismissPreBreak()
        } else if isIdle && idleSeconds < 5 {
            let awayDuration = idleEnteredAt.map { now.timeIntervalSince($0) } ?? threshold
            isIdle = false
            idleEnteredAt = nil

            // User was away for at least idleThresholdMinutes (>= 1 min): eye rest definitely refreshed!
            if settings.eyeEnabled {
                resetEyeTimer(now: now)
            }
            // If away long enough for a meaningful standing break, reset stand timer too
            let standResetThreshold = TimeInterval(min(settings.standDurationSeconds, 15 * 60))
            if settings.standEnabled {
                if awayDuration >= standResetThreshold {
                    resetStandTimer(now: now)
                } else if let saved = idleSavedStandRemaining {
                    standDueAt = now.addingTimeInterval(max(60, saved))
                }
            }
            idleSavedStandRemaining = nil
        }
    }

    // MARK: - Reminder Evaluation & Pre-Break Notice

    private func evaluateReminders(now: Date) {
        // 1. Check if current active rest finished
        if let rest = activeRest {
            if rest.endsAt <= now {
                finishRest(kind: rest.kind, manually: false)
                return
            }
            if rest.kind == .eyeExercise {
                let stagesCount = 4
                let elapsed = max(0, rest.totalDuration - rest.remaining(at: now))
                let ratio = min(0.999, max(0, elapsed / max(1, rest.totalDuration)))
                let stageIdx = min(stagesCount - 1, Int(floor(ratio * Double(stagesCount))))
                if lastEyeExerciseStageIndex >= 0 && stageIdx > lastEyeExerciseStageIndex {
                    playSoundCue(.preBreak)
                }
                lastEyeExerciseStageIndex = stageIdx
            }
            // If switched into light distraction while resting, hide window but keep timer running
            if automationDecision.isLightDistraction || !settings.showRestWindow {
                onRestOverlaySync?(nil, settings)
            } else if !rest.overlayYielded || settings.restWindowTopmost {
                onRestOverlaySync?(rest, settings)
            }
            return
        }

        // 2. Check due reminders (Stand takes priority if both due simultaneously)
        if settings.standEnabled, let due = standDueAt, due <= now {
            beginRest(kind: .stand)
            return
        }
        if settings.eyeEnabled, let due = eyeDueAt, due <= now {
            beginRest(kind: .eye)
            return
        }
    }

    private func evaluatePreBreakNotice(now: Date) {
        guard settings.preBreakNoticeEnabled,
              settings.showRestWindow,
              activeRest == nil,
              !automationDecision.isLightDistraction,
              !automationDecision.isAutoPause,
              !isPaused,
              !isIdle else {
            if preBreakNotice != nil { dismissPreBreak() }
            return
        }

        let lead = settings.preBreakNoticeSeconds
        let candidates: [(ReminderKind, Date, Int, Int)] = [
            settings.standEnabled ? standDueAt.map { (.stand, $0, settings.standIntervalSeconds, settings.standDurationSeconds) } : nil,
            settings.eyeEnabled ? eyeDueAt.map { (.eye, $0, settings.eyeFocusSeconds, settings.eyeRestSeconds) } : nil
        ].compactMap { $0 }

        var chosen: PreBreakNoticeState?
        for (kind, dueAt, focusInterval, restDuration) in candidates {
            // Skip pre-break pill in very short debug intervals (<= 15s)
            guard focusInterval > max(15, lead + 2) else { continue }
            if dismissedPreBreakDueAt[kind] == dueAt { continue }
            let rem = dueAt.timeIntervalSince(now)
            if rem > 0 && rem <= TimeInterval(lead) {
                chosen = PreBreakNoticeState(
                    kind: kind,
                    dueAt: dueAt,
                    totalNoticeSeconds: lead,
                    restDurationSeconds: restDuration
                )
                break
            }
        }

        if let next = chosen {
            let isNewlyShown = preBreakNotice?.kind != next.kind || preBreakNotice?.dueAt != next.dueAt
            preBreakNotice = next
            if isNewlyShown {
                playSoundCue(.preBreak)
            }
            onPreBreakSync?(next, settings)
        } else if preBreakNotice != nil {
            dismissPreBreak()
        }
    }

    private func dismissPreBreak() {
        preBreakNotice = nil
        onPreBreakSync?(nil, settings)
    }

    public func dismissPreBreakForCurrentCycle() {
        if let notice = preBreakNotice {
            dismissedPreBreakDueAt[notice.kind] = notice.dueAt
        }
        dismissPreBreak()
    }

    // MARK: - Rest Lifecycle

    public func beginRest(kind: ReminderKind) {
        if isPaused { resumeFromPause() }
        isIdle = false
        dismissPreBreak()

        let duration: TimeInterval = switch kind {
        case .eye: TimeInterval(settings.eyeRestSeconds)
        case .stand: TimeInterval(settings.standDurationSeconds)
        case .eyeExercise: TimeInterval(settings.eyeExerciseDurationSeconds)
        }
        if kind == .eyeExercise {
            lastEyeExerciseStageIndex = 0
            eyeExerciseSnoozedUntil = nil
        }
        let start = Date()
        let session = ActiveRestSession(
            kind: kind,
            startedAt: start,
            endsAt: start.addingTimeInterval(duration),
            totalDuration: duration,
            overlayYielded: false
        )
        activeRest = session

        sendRestNotification(kind: kind, duration: duration)

        if settings.showRestWindow && !automationDecision.isLightDistraction {
            onRestOverlaySync?(session, settings)
        } else if automationDecision.isLightDistraction {
            statsStore.mutateToday(now: start) { $0.notificationOnly += 1 }
            refreshPublishedStats()
            recordAutomationAction("\(kind.title)只发通知", reason: automationDecision.reason)
        }
        syncUI()
    }

    public func finishRest(kind: ReminderKind, manually: Bool) {
        let current = Date()
        let wasActive = activeRest?.kind == kind
        if wasActive {
            statsStore.mutateToday(now: current) { stats in
                switch kind {
                case .eye, .eyeExercise:
                    stats.eyeDone += 1
                case .stand:
                    stats.standDone += 1
                    stats.standSeconds += settings.standDurationSeconds
                }
                if manually {
                    stats.manualDone += 1
                }
            }
            refreshPublishedStats()

            if kind == .stand {
                lastStandCompletedAt = current
                let hasCustom = !RestStageLibrary.parseCustomStages(settings.standCustomStagesText).isEmpty
                let routineName = hasCustom ? "自定义阶段" : settings.standRoutine.title
                lastStandCompletionLabel = "\(routineName) · \(TimeFormatting.formatHumanMinutes(settings.standDurationSeconds))"
            }

            if !manually {
                playSoundCue(.restComplete)
            }
        }

        activeRest = nil
        lastEyeExerciseStageIndex = -1
        onRestOverlaySync?(nil, settings)

        switch kind {
        case .eye, .eyeExercise:
            if settings.eyeEnabled {
                resetEyeTimer(now: current)
            }
        case .stand:
            resetStandTimer(now: current)
            // Completing a standing break also rests the eyes — reset eye timer so it won't fire immediately after!
            if settings.eyeEnabled {
                resetEyeTimer(now: current)
            }
        }
        syncUI()
    }

    public func snoozeRest(kind: ReminderKind, seconds: TimeInterval = 5 * 60) {
        let current = Date()
        statsStore.mutateToday(now: current) { $0.snoozed += 1 }
        refreshPublishedStats()

        if activeRest?.kind == kind {
            activeRest = nil
            lastEyeExerciseStageIndex = -1
            onRestOverlaySync?(nil, settings)
        }
        dismissPreBreak()

        let newDue = current.addingTimeInterval(seconds)
        switch kind {
        case .eye:
            eyeDueAt = newDue
        case .stand:
            standDueAt = newDue
        case .eyeExercise:
            eyeExerciseSnoozedUntil = newDue
        }
        syncUI()
    }

    public func skipRest(kind: ReminderKind) {
        let current = Date()
        statsStore.mutateToday(now: current) { $0.skipped += 1 }
        refreshPublishedStats()

        if activeRest?.kind == kind {
            activeRest = nil
            lastEyeExerciseStageIndex = -1
            onRestOverlaySync?(nil, settings)
        }
        dismissPreBreak()

        switch kind {
        case .eye:
            resetEyeTimer(now: current)
        case .stand:
            resetStandTimer(now: current)
        case .eyeExercise:
            eyeExerciseSnoozedUntil = nil
        }
        syncUI()
    }

    public func extendActiveRest(by seconds: TimeInterval = 60) {
        guard var session = activeRest else { return }
        session.endsAt = session.endsAt.addingTimeInterval(seconds)
        session.totalDuration += seconds
        activeRest = session
        onRestOverlaySync?(session, settings)
        syncUI()
    }

    public func yieldActiveRestOverlay() {
        guard var session = activeRest, !settings.restWindowTopmost else { return }
        session.overlayYielded = true
        activeRest = session
        onRestOverlaySync?(nil, settings)
        syncUI()
    }

    public func emergencyCloseOverlays() {
        if activeRest != nil {
            endActiveRestWithoutRecording()
        }
        dismissPreBreak()
        if isCheckinOverlayActive {
            isCheckinOverlayActive = false
            onDismissCheckinOverlay?()
        }
        syncUI()
    }

    private func endActiveRestWithoutRecording() {
        let kind = activeRest?.kind
        activeRest = nil
        onRestOverlaySync?(nil, settings)
        if kind == .eye { resetEyeTimer() }
        if kind == .stand { resetStandTimer() }
    }

    // MARK: - Pause / Resume / Reset

    public func togglePause() {
        if isPaused {
            resumeFromPause()
        } else {
            pauseIndefinitely()
        }
    }

    public func pauseIndefinitely() {
        let current = Date()
        internalNow = current
        if !isPaused {
            pauseStartedAt = current
        }
        isPaused = true
        pausedUntil = nil
        isIdle = false
        idleEnteredAt = nil
        idleSavedStandRemaining = nil
        dismissPreBreak()
        onRestOverlaySync?(nil, settings)
        if isCheckinOverlayActive {
            isCheckinOverlayActive = false
            onDismissCheckinOverlay?()
        }
        syncUI()
        rescheduleTick()
    }

    public func pause(for seconds: TimeInterval) {
        let current = Date()
        internalNow = current
        if !isPaused {
            pauseStartedAt = current
        }
        isPaused = true
        pausedUntil = current.addingTimeInterval(seconds)
        isIdle = false
        idleEnteredAt = nil
        idleSavedStandRemaining = nil
        dismissPreBreak()
        onRestOverlaySync?(nil, settings)
        syncUI()
        rescheduleTick()
    }

    public func pauseToday() {
        let calendar = Calendar.current
        let tomorrowStart = calendar.nextDate(
            after: Date(),
            matching: DateComponents(hour: 0, minute: 0, second: 0),
            matchingPolicy: .nextTime
        ) ?? Date().addingTimeInterval(8 * 3600)
        pause(for: max(60, tomorrowStart.timeIntervalSinceNow))
    }

    public func resumeFromPause() {
        guard isPaused else { return }
        let current = Date()
        internalNow = current
        lastTickAt = current
        if let started = pauseStartedAt {
            let delta = max(0, current.timeIntervalSince(started))
            shiftAllDates(by: delta)
        }
        isPaused = false
        pauseStartedAt = nil
        pausedUntil = nil
        if let rest = activeRest, !rest.overlayYielded, settings.showRestWindow, !automationDecision.isLightDistraction {
            onRestOverlaySync?(rest, settings)
        }
        syncUI()
        rescheduleTick()
    }

    public func resetAllTimers(now: Date = Date()) {
        internalNow = now
        if isPaused {
            pauseStartedAt = now
        }
        activeRest = nil
        eyeExerciseSnoozedUntil = nil
        dismissPreBreak()
        onRestOverlaySync?(nil, settings)
        resetEyeTimer(now: now)
        resetStandTimer(now: now)
        syncUI()
        rescheduleTick()
    }

    public func resetEyeTimer(now: Date = Date()) {
        eyeDueAt = settings.eyeEnabled ? now.addingTimeInterval(TimeInterval(settings.eyeFocusSeconds)) : nil
        dismissedPreBreakDueAt.removeValue(forKey: .eye)
    }

    public func resetStandTimer(now: Date = Date()) {
        standDueAt = settings.standEnabled ? now.addingTimeInterval(TimeInterval(settings.standIntervalSeconds)) : nil
        dismissedPreBreakDueAt.removeValue(forKey: .stand)
    }

    private func shiftAllDates(by seconds: TimeInterval) {
        eyeDueAt = eyeDueAt?.addingTimeInterval(seconds)
        standDueAt = standDueAt?.addingTimeInterval(seconds)
        eyeExerciseSnoozedUntil = eyeExerciseSnoozedUntil?.addingTimeInterval(seconds)
        if var rest = activeRest {
            rest.endsAt = rest.endsAt.addingTimeInterval(seconds)
            activeRest = rest
        }
    }

    private func shiftDueDatesOnly(by seconds: TimeInterval) {
        eyeDueAt = eyeDueAt?.addingTimeInterval(seconds)
        standDueAt = standDueAt?.addingTimeInterval(seconds)
    }

    // MARK: - Countdown Helpers

    public func remaining(until date: Date?) -> TimeInterval {
        guard let date else { return 0 }
        let ref = isPaused ? (pauseStartedAt ?? internalNow) : internalNow
        return max(0, date.timeIntervalSince(ref))
    }

    public var eyeDisplayRemaining: TimeInterval {
        if let rest = activeRest, rest.kind == .eye {
            return remaining(until: rest.endsAt)
        }
        return remaining(until: eyeDueAt)
    }

    public var standDisplayRemaining: TimeInterval {
        if let rest = activeRest, rest.kind == .stand {
            return remaining(until: rest.endsAt)
        }
        return remaining(until: standDueAt)
    }

    public var eyeProgress: Double {
        if let rest = activeRest, rest.kind == .eye {
            return rest.progress(at: internalNow)
        }
        guard settings.eyeEnabled, settings.eyeFocusSeconds > 0 else { return 0 }
        return min(1, max(0, 1.0 - eyeDisplayRemaining / Double(settings.eyeFocusSeconds)))
    }

    public var standProgress: Double {
        if let rest = activeRest, rest.kind == .stand {
            return rest.progress(at: internalNow)
        }
        guard settings.standEnabled, settings.standIntervalSeconds > 0 else { return 0 }
        return min(1, max(0, 1.0 - standDisplayRemaining / Double(settings.standIntervalSeconds)))
    }

    public var statusHeadline: String {
        if isPaused {
            if let until = pausedUntil {
                return "暂停到 \(TimeFormatting.formatClockTime(until))"
            }
            return "已暂停所有计时"
        }
        if isIdle {
            return "离座空闲 · 自动暂停"
        }
        if let rest = activeRest {
            switch rest.kind {
            case .eye: return "眼睛休息中"
            case .stand: return "站立活动中"
            case .eyeExercise: return "眼保健操进行中"
            }
        }
        switch automationDecision {
        case .autoPause(let reason, _): return reason
        case .lightDistraction(let reason, _): return reason
        case .normal: return "节奏运行中"
        }
    }

    // MARK: - Automation State

    public func toggleManualFocusMode() {
        manualFocusMode.toggle()
        refreshAutomationState(forceCalendar: false)
        if automationDecision.isLightDistraction {
            dismissPreBreak()
            onRestOverlaySync?(nil, settings)
        } else if let rest = activeRest, !rest.overlayYielded, settings.showRestWindow {
            onRestOverlaySync?(rest, settings)
        }
        syncUI()
    }

    public func refreshAutomationState(forceCalendar: Bool, now: Date = Date()) {
        if let front = NSWorkspace.shared.frontmostApplication {
            let bid = front.bundleIdentifier
            let name = front.localizedName
            if frontmostBundleID != bid { frontmostBundleID = bid }
            if frontmostAppName != name { frontmostAppName = name }
            if front.processIdentifier != ProcessInfo.processInfo.processIdentifier {
                if lastExternalBundleID != bid { lastExternalBundleID = bid }
                if lastExternalAppName != name { lastExternalAppName = name }
            }
        }

        let activeCal = settings.autoFocusModeEnabled && settings.calendarFocusModeEnabled
            ? calendarMonitor.activeEvent(
                autoPauseTokens: settings.calendarAutoPauseTokens,
                focusTokens: settings.calendarFocusTokens,
                forceRefresh: forceCalendar,
                now: now
            )
            : nil
        if currentCalendarEventTitle != activeCal?.title {
            currentCalendarEventTitle = activeCal?.title
        }

        // Only detect genuine fullscreen/presentation mode (avoid false positives from global auto-hide Dock)
        let opts = NSApp.currentSystemPresentationOptions
        let presentationMask: NSApplication.PresentationOptions = [.fullScreen, .hideDock, .hideMenuBar]
        let isPresenting = !opts.intersection(presentationMask).isEmpty

        let ctx = AutomationContext(
            frontmostAppName: frontmostAppName,
            frontmostBundleID: frontmostBundleID,
            manualFocusMode: manualFocusMode,
            presentationModeActive: isPresenting,
            calendarEventTitle: activeCal?.title,
            calendarEventSearchText: activeCal?.searchText,
            currentMinuteOfDay: TimeFormatting.currentMinuteOfDay(for: now)
        )
        let newDecision = AutomationPolicyEvaluator.evaluate(settings: settings, context: ctx)
        if automationDecision != newDecision {
            automationDecision = newDecision
        }

        let nowAutoPaused = newDecision.isAutoPause && !isPaused
        if nowAutoPaused && !wasAutoPaused {
            statsStore.mutateToday(now: now) { $0.autoPauseSessions += 1 }
            refreshPublishedStats()
            recordAutomationAction("自动暂停开始", reason: newDecision.reason)
        } else if !nowAutoPaused && wasAutoPaused {
            flushUnsavedAutoPauseSeconds()
            recordAutomationAction("自动暂停结束", reason: "恢复正常计时")
        }
        wasAutoPaused = nowAutoPaused
    }

    private func flushUnsavedAutoPauseSeconds() {
        guard unsavedAutoPauseSeconds > 0 else { return }
        unsavedAutoPauseSeconds = 0
        statsStore.save()
        refreshPublishedStats()
    }

    private func recordAutomationAction(_ action: String, reason: String) {
        let text = reason.isEmpty ? action : "\(action) · \(reason)"
        let date = Date()
        lastAutomationActionText = text
        lastAutomationActionAt = date
        UserDefaults.standard.set(text, forKey: SettingsKeys.lastAutomationActionText)
        UserDefaults.standard.set(date, forKey: SettingsKeys.lastAutomationActionAt)
    }

    // MARK: - Scheduled Eye Exercise Reminder (e.g. 11:00 & 16:00)

    private func evaluateEyeExercise(now: Date) {
        guard settings.eyeExerciseEnabled, activeRest == nil else { return }

        if let snoozed = eyeExerciseSnoozedUntil {
            guard snoozed <= now else { return }
            eyeExerciseSnoozedUntil = nil
            beginRest(kind: .eyeExercise)
            return
        }

        let todayKey = TimeFormatting.todayKey(for: now)
        if eyeExerciseFiredDateKey != todayKey {
            eyeExerciseFiredDateKey = todayKey
            eyeExerciseFiredMinutes = []
        }

        let currentMinute = TimeFormatting.currentMinuteOfDay(for: now)
        for slot in settings.eyeExerciseTimes {
            if eyeExerciseFiredMinutes.contains(slot) { continue }
            let diff = currentMinute - slot
            if diff < 0 { continue }
            if diff > 15 {
                // Missed by more than 15 minutes — mark handled so we don't fire hours later
                markEyeExerciseSlotHandled(slot, dateKey: todayKey)
                continue
            }
            markEyeExerciseSlotHandled(slot, dateKey: todayKey)
            beginRest(kind: .eyeExercise)
            return
        }
    }

    private func skipScheduledEyeExerciseWhilePaused(now: Date) {
        guard settings.eyeExerciseEnabled else { return }
        let todayKey = TimeFormatting.todayKey(for: now)
        if eyeExerciseFiredDateKey != todayKey {
            eyeExerciseFiredDateKey = todayKey
            eyeExerciseFiredMinutes = []
        }
        let currentMinute = TimeFormatting.currentMinuteOfDay(for: now)
        for slot in settings.eyeExerciseTimes where !eyeExerciseFiredMinutes.contains(slot) && currentMinute >= slot {
            markEyeExerciseSlotHandled(slot, dateKey: todayKey)
        }
    }

    private func markEyeExerciseSlotHandled(_ minute: Int, dateKey: String) {
        eyeExerciseFiredDateKey = dateKey
        eyeExerciseFiredMinutes.insert(minute)
        UserDefaults.standard.set(dateKey, forKey: SettingsKeys.eyeExerciseFiredDate)
        UserDefaults.standard.set(Array(eyeExerciseFiredMinutes).sorted(), forKey: SettingsKeys.eyeExerciseFiredMinutes)
    }

    // MARK: - Checkin Reminder

    private func evaluateCheckin(now: Date) {
        switch CheckinSchedule.evaluate(
            settings: settings,
            lastFiredDateKey: checkinLastFiredDateKey,
            now: now
        ) {
        case .skip:
            return
        case .markMissedToday(let dateKey):
            // Missed today's minute — mark handled so we don't ambush at night
            markCheckinHandledToday(dateKey: dateKey)
        case .fireNow(let dateKey):
            if isPaused {
                markCheckinHandledToday(dateKey: dateKey)
                return
            }
            presentCheckinOverlay(markToday: true, dateKey: dateKey)
        }
    }

    public func presentCheckinOverlay(markToday: Bool, dateKey: String? = nil) {
        if markToday { markCheckinHandledToday(dateKey: dateKey) }
        isCheckinOverlayActive = true
        onPresentCheckinOverlay?()
    }

    public func confirmCheckinDismissed() {
        isCheckinOverlayActive = false
        onDismissCheckinOverlay?()
    }

    public func markCheckinHandledToday(dateKey: String? = nil) {
        let key = dateKey ?? TimeFormatting.todayKey()
        checkinLastFiredDateKey = key
        UserDefaults.standard.set(key, forKey: SettingsKeys.checkinLastFiredDate)
    }

    // MARK: - Sound Cues & System Notifications

    public enum SoundCue {
        case preBreak
        case restComplete
    }

    public func playSoundCue(_ cue: SoundCue, force: Bool = false) {
        guard force || settings.soundEnabled else { return }
        let name: NSSound.Name
        let volume: Float
        switch cue {
        case .preBreak:
            name = NSSound.Name("Tink")
            volume = 0.22
        case .restComplete:
            name = NSSound.Name("Glass")
            volume = 0.38
        }
        if let sound = NSSound(named: name) {
            sound.volume = volume
            sound.play()
        }
    }

    private func sendRestNotification(kind: ReminderKind, duration: TimeInterval) {
        guard settings.notificationsEnabled else { return }
        let content = UNMutableNotificationContent()
        switch kind {
        case .stand:
            content.title = "该站起来活动了"
            content.body = "跟着阶段建议舒展 \(TimeFormatting.formatDuration(duration))，打断久坐。"
        case .eyeExercise:
            content.title = "眼保健操时间到了"
            content.body = "四节穴位按揉（\(TimeFormatting.formatHumanMinutes(Int(duration)))），闭上眼睛放松眼周。"
        case .eye:
            if settings.eyeMode == .pomodoro {
                content.title = "番茄休息时间"
                content.body = "离开屏幕 \(TimeFormatting.formatDuration(duration))，喝口水再继续。"
            } else {
                content.title = "该抬头看看远处了"
                content.body = "眺望 6 米外 \(TimeFormatting.formatDuration(duration))，让眼睛放松一下。"
            }
        }
        content.sound = .default
        let req = UNNotificationRequest(identifier: "eyerest-\(UUID().uuidString)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }

    // MARK: - URL Automation Handling

    @discardableResult
    public func handleAutomationURL(_ url: URL) -> Bool {
        guard let route = AutomationRoute.parse(url) else { return false }
        switch route {
        case .openSettings(let tab):
            onOpenSettings?(SettingsTab.fromRouteToken(tab))
        case .focus(let mode):
            switch mode {
            case .on: manualFocusMode = true
            case .off: manualFocusMode = false
            case .toggle: manualFocusMode.toggle()
            }
            refreshAutomationState(forceCalendar: false)
            if automationDecision.isLightDistraction {
                dismissPreBreak()
                onRestOverlaySync?(nil, settings)
            }
        case .pauseIndefinitely:
            pauseIndefinitely()
        case .pauseToggle:
            togglePause()
        case .pause(let seconds):
            pause(for: seconds)
        case .pauseToday:
            pauseToday()
        case .resume:
            resumeFromPause()
        case .startRest(let kind):
            beginRest(kind: kind)
        case .quickProfile(let profile):
            applyQuickProfile(profile)
        case .quickRhythm(let token):
            applyQuickRhythm(token)
        case .checkinPreview:
            presentCheckinOverlay(markToday: false)
        case .emergencyClose:
            emergencyCloseOverlays()
        case .importBackup:
            onOpenSettings?(.stats)
            onRequestImportBackup?()
        case .copyDiagnostics:
            copyDiagnosticsToPasteboard()
        }
        syncUI()
        return true
    }

    // MARK: - Launch at Login (SMAppService + Legacy LaunchAgent Cleanup)

    public func applyLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        removeLegacyLaunchAgentIfPresent()
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLoginError = "系统登录项更新失败：\(error.localizedDescription)"
        }
    }

    private func removeLegacyLaunchAgentIfPresent() {
        let plistPath = ("~/Library/LaunchAgents/\(Brand.bundleIdentifier).plist" as NSString).expandingTildeInPath
        guard FileManager.default.fileExists(atPath: plistPath) else { return }
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        task.arguments = ["bootout", "gui/\(getuid())", plistPath]
        try? task.run()
        task.waitUntilExit()
        try? FileManager.default.removeItem(atPath: plistPath)
    }

    // MARK: - System Observers (Sleep / Wake / Screen / App Switch)

    private func installSystemObservers() {
        let ws = NSWorkspace.shared.notificationCenter
        let nc = NotificationCenter.default

        let suspendNames: [Notification.Name] = [
            NSWorkspace.willSleepNotification,
            NSWorkspace.screensDidSleepNotification,
            NSWorkspace.sessionDidResignActiveNotification
        ]
        for name in suspendNames {
            observers.append(ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.handleSystemSuspend() }
            })
        }

        let wakeNames: [Notification.Name] = [
            NSWorkspace.didWakeNotification,
            NSWorkspace.screensDidWakeNotification,
            NSWorkspace.sessionDidBecomeActiveNotification
        ]
        for name in wakeNames {
            observers.append(ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.handleSystemWake() }
            })
        }

        observers.append(ws.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.handleFrontmostAppChanged() }
        })

        observers.append(ws.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.refreshAutomationState(forceCalendar: false)
                self?.syncUI()
            }
        })

        observers.append(nc.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.handleScreenParametersChanged() }
        })

        observers.append(nc.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.activeRest != nil, !self.settings.restWindowTopmost else { return }
                self.yieldActiveRestOverlay()
            }
        })

        observers.append(nc.addObserver(forName: .EKEventStoreChanged, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.calendarMonitor.invalidateCache()
                self?.refreshAutomationState(forceCalendar: true)
                self?.syncUI()
            }
        })
    }

    private func handleSystemSuspend() {
        suspendedAt = Date()
        dismissPreBreak()
        onRestOverlaySync?(nil, settings)
    }

    private func handleSystemWake() {
        let current = Date()
        let away = suspendedAt.map { current.timeIntervalSince($0) } ?? 0
        suspendedAt = nil

        // Settle expired rest if it ended during sleep/lock (unless manually paused)
        if !isPaused, let rest = activeRest, rest.endsAt <= current {
            finishRest(kind: rest.kind, manually: false)
        } else if activeRest == nil && !isPaused {
            // If away >= 3 minutes during sleep/lock, give fresh eye timer (and stand timer if >= 15 min)
            if away >= 3 * 60 && settings.eyeEnabled {
                resetEyeTimer(now: current)
            }
            if away >= 15 * 60 && settings.standEnabled {
                resetStandTimer(now: current)
            }
        }

        refreshAutomationState(forceCalendar: true, now: current)
        if let rest = activeRest, !rest.overlayYielded, settings.showRestWindow, !automationDecision.isLightDistraction {
            onRestOverlaySync?(rest, settings)
        }
        if isCheckinOverlayActive {
            onPresentCheckinOverlay?()
        }
        syncUI()
    }

    private func handleFrontmostAppChanged() {
        refreshAutomationState(forceCalendar: false)
        if let front = NSWorkspace.shared.frontmostApplication,
           front.processIdentifier != ProcessInfo.processInfo.processIdentifier,
           activeRest != nil,
           !settings.restWindowTopmost {
            yieldActiveRestOverlay()
        }
        syncUI()
        rescheduleTick()
    }

    private func handleScreenParametersChanged() {
        if let rest = activeRest, !rest.overlayYielded, settings.showRestWindow, !automationDecision.isLightDistraction {
            onRestOverlaySync?(rest, settings)
        }
        if isCheckinOverlayActive {
            onPresentCheckinOverlay?()
        }
    }

    // MARK: - Diagnostics & Updates

    public func refreshPublishedStats() {
        todayStats = statsStore.today
        recentHistory = statsStore.recentEntries(days: 30)
        streakDays = statsStore.currentStreakDays()
    }

    public func diagnosticSnapshot() -> String {
        let bundle = Bundle.main
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        let screens = NSScreen.screens.enumerated().map { idx, s in
            "屏\(idx + 1) \(Int(s.frame.width))x\(Int(s.frame.height))"
        }.joined(separator: ", ")
        return """
        \(Brand.name) v\(version) (\(build))
        系统：macOS \(ProcessInfo.processInfo.operatingSystemVersionString)
        安装路径：\(bundle.bundlePath)
        显示器：\(NSScreen.screens.count) 块（\(screens)）
        当前状态：\(statusHeadline)
        眼休：\(settings.eyeEnabled ? "\(TimeFormatting.formatDuration(eyeDisplayRemaining))（\(settings.eyeFocusSeconds)s/\(settings.eyeRestSeconds)s）" : "关")
        站立：\(settings.standEnabled ? "\(TimeFormatting.formatDuration(standDisplayRemaining))（\(settings.standIntervalSeconds)s/\(settings.standDurationSeconds)s）" : "关")
        自动化：\(automationDecision.actionTitle) · \(automationDecision.reason)
        今日统计：\(statsStore.digestText())
        """
    }

    public func copyDiagnosticsToPasteboard() {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(diagnosticSnapshot(), forType: .string)
    }

    public func checkForUpdates() {
        updateStatusMessage = "正在检查 GitHub 最新版本…"
        let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"

        Task {
            do {
                var req = URLRequest(url: Brand.releasesLatestAPIURL)
                req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
                req.timeoutInterval = 10
                let (data, _) = try await URLSession.shared.data(for: req)
                guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let tagName = json["tag_name"] as? String else {
                    updateStatusMessage = "未找到公开发布版本"
                    return
                }
                let latest = tagName.hasPrefix("v") ? String(tagName.dropFirst()) : tagName
                if compareVersions(latest, currentVersion) > 0 {
                    updateStatusMessage = "发现新版本 v\(latest)（当前 v\(currentVersion)）"
                    if let htmlURL = json["html_url"] as? String, let url = URL(string: htmlURL) {
                        NSWorkspace.shared.open(url)
                    }
                } else {
                    updateStatusMessage = "已是最新版本（v\(currentVersion)）"
                }
            } catch {
                updateStatusMessage = "检查更新失败：网络不可用"
            }
        }
    }

    private func compareVersions(_ a: String, _ b: String) -> Int {
        let pa = a.split(separator: ".").compactMap { Int($0) }
        let pb = b.split(separator: ".").compactMap { Int($0) }
        let n = max(pa.count, pb.count)
        for i in 0..<n {
            let va = i < pa.count ? pa[i] : 0
            let vb = i < pb.count ? pb[i] : 0
            if va != vb { return va < vb ? -1 : 1 }
        }
        return 0
    }

    public func syncUI() {
        onStatusNeedsUpdate?()
    }
}
