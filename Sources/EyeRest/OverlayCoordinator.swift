import AppKit
import Darwin
import EyeRestCore
import SwiftUI

// MARK: - Keyable Borderless Overlay Window with Accidental Keyboard Guard

private final class KeyableOverlayWindow: NSWindow {
    var onKeyAction: ((NSEvent) -> Bool)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func keyDown(with event: NSEvent) {
        if let handled = onKeyAction?(event), handled {
            return
        }
        // Swallow unhandled keys so they don't beep on borderless overlays
    }
}

private final class NonActivatingFloatingPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

// MARK: - Overlay Coordinator (Multi-Monitor Rest, Pre-Break Pill, Daily Summary, Multi-Monitor Checkin, Settings)

@MainActor
public final class OverlayCoordinator: NSObject, NSWindowDelegate {
    private unowned let engine: AppEngine

    public var hasVisibleOverlayOrSettings: Bool {
        !restWindows.isEmpty
            || !checkinWindows.isEmpty
            || (settingsWindow?.isVisible == true)
    }

    private var restWindows: [NSWindow] = []
    private var restKeyboardGuardUntil: Date = .distantPast
    private var activeRestKindShown: ReminderKind?
    private var activeRestTopmostShown: Bool?
    private var activeRestMultiMonitorShown: Bool?
    private var activeRestScreenCountShown: Int = 0

    private var preBreakPanel: NonActivatingFloatingPanel?
    private var preBreakHostingView: NSHostingView<PreBreakNoticeView>?

    private var checkinWindows: [NSWindow] = []
    private var checkinKeyboardGuardUntil: Date = .distantPast

    private var settingsWindow: NSWindow?

    public init(engine: AppEngine) {
        self.engine = engine
        super.init()
    }

    public func windowWillClose(_ notification: Notification) {
        guard let win = notification.object as? NSWindow else { return }
        if win === settingsWindow {
            // Detach SwiftUI hosting tree while Settings is closed so it uses 0 CPU in background
            settingsWindow?.contentView = nil
            settingsWindow = nil
            engine.rescheduleTick()
            malloc_zone_pressure_relief(nil, 0)
        }
    }

    // MARK: - Multi-Monitor Rest Overlays

    public func syncRestOverlay(session: ActiveRestSession?, settings: EyeRestSettings) {
        guard let session else {
            dismissRestOverlays()
            return
        }
        engine.syncNowForUI()

        let targetScreens = targetScreensForOverlay(multiMonitor: settings.multiMonitorOverlayEnabled)
        let needsRebuild = restWindows.isEmpty
            || activeRestKindShown != session.kind
            || activeRestTopmostShown != settings.restWindowTopmost
            || activeRestMultiMonitorShown != settings.multiMonitorOverlayEnabled
            || activeRestScreenCountShown != targetScreens.count

        if !needsRebuild {
            // Verify frames still match screens (e.g. resolution or arrangement changed)
            let framesMatch = zip(restWindows, targetScreens).allSatisfy { win, scr in
                NSEqualRects(win.frame.integral, scr.frame.integral)
            }
            if framesMatch {
                return
            }
        }

        dismissRestOverlays(animated: false)

        let guardUntil = Date().addingTimeInterval(2.0)
        restKeyboardGuardUntil = guardUntil
        activeRestKindShown = session.kind
        activeRestTopmostShown = settings.restWindowTopmost
        activeRestMultiMonitorShown = settings.multiMonitorOverlayEnabled
        activeRestScreenCountShown = targetScreens.count

        let primaryScreen = preferredPrimaryScreen(from: targetScreens)
        var created: [NSWindow] = []

        for screen in targetScreens {
            let isPrimary = (screen == primaryScreen)
            let win = KeyableOverlayWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            win.setFrame(screen.frame, display: false)
            win.isOpaque = false
            win.backgroundColor = .clear
            win.hasShadow = false
            win.isReleasedWhenClosed = false
        win.delegate = self
            win.level = settings.restWindowTopmost ? .statusBar : .normal
            win.collectionBehavior = settings.restWindowTopmost
                ? [.canJoinAllSpaces, .fullScreenAuxiliary]
                : [.managed]

            win.onKeyAction = { [weak self] event in
                guard let self else { return true }
                // 2-second accidental dismiss guard when typing!
                if Date() < self.restKeyboardGuardUntil {
                    return true
                }
                guard let rest = self.engine.activeRest else { return true }
                let keyCode = event.keyCode
                let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
                if keyCode == 36 || keyCode == 76 { // Return / Enter
                    self.engine.finishRest(kind: rest.kind, manually: true)
                    return true
                }
                if keyCode == 53 { // Escape
                    self.engine.skipRest(kind: rest.kind)
                    return true
                }
                if chars == "s" {
                    let snoozeSeconds: TimeInterval = rest.kind == .eyeExercise ? 10 * 60 : 5 * 60
                    self.engine.snoozeRest(kind: rest.kind, seconds: snoozeSeconds)
                    return true
                }
                if chars == "+" || chars == "=" {
                    self.engine.extendActiveRest(by: 60)
                    return true
                }
                return true
            }

            let rootView = RestOverlayView(
                engine: engine,
                isPrimaryScreen: isPrimary,
                keyboardGuardUntil: guardUntil,
                onFinish: { [weak self] in
                    guard let kind = self?.engine.activeRest?.kind else { return }
                    self?.engine.finishRest(kind: kind, manually: true)
                },
                onSnooze: { [weak self] in
                    guard let kind = self?.engine.activeRest?.kind else { return }
                    let snoozeSeconds: TimeInterval = kind == .eyeExercise ? 10 * 60 : 5 * 60
                    self?.engine.snoozeRest(kind: kind, seconds: snoozeSeconds)
                },
                onExtend: { [weak self] in
                    self?.engine.extendActiveRest(by: 60)
                },
                onSkip: { [weak self] in
                    guard let kind = self?.engine.activeRest?.kind else { return }
                    self?.engine.skipRest(kind: kind)
                },
                onYieldBackgroundTap: { [weak self] in
                    self?.engine.yieldActiveRestOverlay()
                }
            )

            let hosting = NSHostingView(rootView: rootView)
            hosting.frame = NSRect(origin: .zero, size: screen.frame.size)
            hosting.autoresizingMask = [.width, .height]
            win.contentView = hosting

            win.alphaValue = 0
            if settings.restWindowTopmost {
                win.orderFrontRegardless()
                if isPrimary {
                    NSApp.activate(ignoringOtherApps: true)
                    win.makeKeyAndOrderFront(nil)
                }
            } else {
                win.orderFront(nil)
            }

            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.32
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                win.animator().alphaValue = 1.0
            }

            created.append(win)
        }

        restWindows = created
    }

    public func dismissRestOverlays(animated: Bool = true) {
        let windows = restWindows
        restWindows = []
        activeRestKindShown = nil
        activeRestTopmostShown = nil
        activeRestMultiMonitorShown = nil
        activeRestScreenCountShown = 0

        guard !windows.isEmpty else { return }
        if !animated {
            for win in windows { win.orderOut(nil); win.contentView = nil; win.close() }
            malloc_zone_pressure_relief(nil, 0)
            return
        }

        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.22
            ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
            for win in windows {
                win.animator().alphaValue = 0
            }
        }, completionHandler: {
            Task { @MainActor in
                for win in windows {
                    win.orderOut(nil)
                    win.contentView = nil
                    win.close()
                }
                malloc_zone_pressure_relief(nil, 0)
            }
        })
    }

    // MARK: - Pre-Break Floating Pill (Non-Activating)

    public func syncPreBreakNotice(_ notice: PreBreakNoticeState?, settings: EyeRestSettings) {
        guard let notice else {
            dismissPreBreakPanel()
            return
        }

        let view = PreBreakNoticeView(
            notice: notice,
            now: engine.now,
            onSnooze: { [weak self] in self?.engine.snoozeRest(kind: notice.kind) },
            onSkip: { [weak self] in self?.engine.skipRest(kind: notice.kind) },
            onStartNow: { [weak self] in self?.engine.beginRest(kind: notice.kind) },
            onDismiss: { [weak self] in self?.engine.dismissPreBreakForCurrentCycle() }
        )

        if preBreakPanel != nil, let host = preBreakHostingView {
            host.rootView = view
            return
        }

        let panel = NonActivatingFloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: 312, height: 112),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false

        let host = NSHostingView(rootView: view)
        panel.contentView = host
        let fitting = host.fittingSize
        panel.setContentSize(NSSize(width: max(312, fitting.width), height: max(108, fitting.height)))
        positionPreBreakPanel(panel)

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.24
            ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }

        preBreakPanel = panel
        preBreakHostingView = host
    }

    private func positionPreBreakPanel(_ panel: NSPanel) {
        let screen = preferredPrimaryScreen(from: NSScreen.screens) ?? NSScreen.main ?? NSScreen.screens.first
        guard let visible = screen?.visibleFrame else { return }
        let margin: CGFloat = 16
        let origin = NSPoint(
            x: visible.maxX - panel.frame.width - margin,
            y: visible.maxY - panel.frame.height - margin
        )
        panel.setFrameOrigin(origin)
    }

    private func dismissPreBreakPanel() {
        guard let panel = preBreakPanel else { return }
        preBreakPanel = nil
        preBreakHostingView = nil
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.18
            panel.animator().alphaValue = 0
        }, completionHandler: {
            Task { @MainActor in
                panel.orderOut(nil)
                panel.contentView = nil
                panel.close()
                malloc_zone_pressure_relief(nil, 0)
            }
        })
    }

    // MARK: - Multi-Monitor Checkin Overlay

    public func presentCheckinOverlay() {
        dismissCheckinOverlays(animated: false)

        let screens = targetScreensForOverlay(multiMonitor: true)
        let primaryScreen = preferredPrimaryScreen(from: screens)
        let guardUntil = Date().addingTimeInterval(1.5)
        checkinKeyboardGuardUntil = guardUntil

        var created: [NSWindow] = []
        for screen in screens {
            let isPrimary = (screen == primaryScreen)
            let win = KeyableOverlayWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            win.setFrame(screen.frame, display: false)
            win.isOpaque = false
            win.backgroundColor = .clear
            win.hasShadow = false
            win.isReleasedWhenClosed = false
        win.delegate = self
            // Higher than rest overlay: appears above presentations/fullscreen
            win.level = .screenSaver
            win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

            win.onKeyAction = { [weak self] event in
                guard let self else { return true }
                // Only Return (after 1.5s guard) confirms checkin; Escape NEVER dismisses checkin
                if Date() >= self.checkinKeyboardGuardUntil && (event.keyCode == 36 || event.keyCode == 76) {
                    self.engine.confirmCheckinDismissed()
                }
                return true
            }

            let rootView = CheckinOverlayView(
                engine: engine,
                isPrimaryScreen: isPrimary,
                keyboardGuardUntil: guardUntil,
                onConfirm: { [weak self] in
                    self?.engine.confirmCheckinDismissed()
                }
            )
            let host = NSHostingView(rootView: rootView)
            host.frame = NSRect(origin: .zero, size: screen.frame.size)
            host.autoresizingMask = [.width, .height]
            win.contentView = host

            win.alphaValue = 0
            win.orderFrontRegardless()
            if isPrimary {
                NSApp.activate(ignoringOtherApps: true)
                win.makeKeyAndOrderFront(nil)
            }
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.28
                win.animator().alphaValue = 1
            }
            created.append(win)
        }
        checkinWindows = created
    }

    public func dismissCheckinOverlays(animated: Bool = true) {
        let windows = checkinWindows
        checkinWindows = []
        guard !windows.isEmpty else { return }
        if !animated {
            for win in windows { win.orderOut(nil); win.contentView = nil; win.close() }
            malloc_zone_pressure_relief(nil, 0)
            return
        }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.20
            for win in windows { win.animator().alphaValue = 0 }
        }, completionHandler: {
            Task { @MainActor in
                for win in windows { win.orderOut(nil); win.contentView = nil; win.close() }
                malloc_zone_pressure_relief(nil, 0)
            }
        })
    }

    // MARK: - Settings Window

    public func openSettings(tab: SettingsTab) {
        engine.syncNowForUI()
        engine.selectedSettingsTab = tab

        if let existing = settingsWindow {
            ensureWindowVisibleOnCurrentScreens(existing)
            NSApp.activate(ignoringOtherApps: true)
            existing.makeKeyAndOrderFront(nil)
            return
        }

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 920, height: 640),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        win.title = "\(Brand.name) 设置"
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.minSize = NSSize(width: 860, height: 590)
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.setFrameAutosaveName("SongYiXiaSettingsWindowFrame")
        win.contentView = NSHostingView(rootView: SettingsRootView(engine: engine))

        if !win.setFrameUsingName("SongYiXiaSettingsWindowFrame") {
            win.center()
        }
        ensureWindowVisibleOnCurrentScreens(win)
        settingsWindow = win

        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }

    // MARK: - Screen Helpers

    private func targetScreensForOverlay(multiMonitor: Bool) -> [NSScreen] {
        let all = NSScreen.screens
        guard !all.isEmpty else { return [] }
        if multiMonitor {
            return all
        }
        if let primary = preferredPrimaryScreen(from: all) {
            return [primary]
        }
        return [all[0]]
    }

    /// Prefer screen containing the mouse cursor (so the interactive card appears where the user is actually looking!)
    private func preferredPrimaryScreen(from screens: [NSScreen]) -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        if let underMouse = screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) {
            return underMouse
        }
        return NSScreen.main ?? screens.first
    }

    private func ensureWindowVisibleOnCurrentScreens(_ window: NSWindow) {
        let isOnAnyScreen = NSScreen.screens.contains { $0.visibleFrame.intersects(window.frame) }
        if !isOnAnyScreen {
            window.center()
        }
    }
}
