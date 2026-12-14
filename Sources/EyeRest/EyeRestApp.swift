import AppKit
import Darwin
import EyeRestCore
import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

@main
@MainActor
final class EyeRestApp: NSObject, NSApplicationDelegate, NSPopoverDelegate, UNUserNotificationCenterDelegate {
    private static var singleInstanceLockFD: Int32 = -1

    private var engine: AppEngine!
    private var overlays: OverlayCoordinator!
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var popoverHostingController: NSHostingController<MenuBarPopoverView>?
    private var rightClickMenu: NSMenu!
    private var moreMenu: NSMenu!
    private var globalClickMonitor: Any?
    private var idleReclaimWork: DispatchWorkItem?
    private var lastIconStyle: MenuBarIconStyle?
    private var lastIconState: MenuBarIconRenderer.VisualState?
    private var lastStatusTitle: String = "__init__"
    private var lastStatusTooltip: String = ""

    static func main() {
        let app = NSApplication.shared
        let delegate = EyeRestApp()
        app.delegate = delegate
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard acquireSingleInstanceLock() else {
            DistributedNotificationCenter.default().post(
                name: Brand.openSettingsDistributedNotification,
                object: nil
            )
            NSApp.terminate(nil)
            return
        }

        NSApp.setActivationPolicy(.accessory)
        installMainMenuForShortcuts()

        engine = AppEngine()
        overlays = OverlayCoordinator(engine: engine)

        wireCallbacks()
        setupStatusItemAndPopover()
        setupNotifications()
        setupExternalEvents()

        engine.start()
        updateStatusItemAppearance()
        scheduleIdleReclaim(after: 3.0)
    }

    func applicationWillTerminate(_ notification: Notification) {
        idleReclaimWork?.cancel()
        removeGlobalClickMonitor()
        engine?.stopAndFlush()
    }

    private func removeGlobalClickMonitor() {
        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
            globalClickMonitor = nil
        }
    }

    private func scheduleIdleReclaim(after delay: TimeInterval) {
        idleReclaimWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, !self.popover.isShown, !self.overlays.hasVisibleOverlayOrSettings else { return }
            malloc_zone_pressure_relief(nil, 0)
        }
        idleReclaimWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Single-Instance File Lock

    private func acquireSingleInstanceLock() -> Bool {
        let cachesDir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        try? FileManager.default.createDirectory(at: cachesDir, withIntermediateDirectories: true)
        let lockPath = cachesDir.appendingPathComponent("\(Brand.bundleIdentifier).lock").path
        let fd = open(lockPath, O_CREAT | O_RDWR, 0o600)
        guard fd >= 0 else { return true }
        if flock(fd, LOCK_EX | LOCK_NB) != 0 {
            close(fd)
            return false
        }
        Self.singleInstanceLockFD = fd
        return true
    }

    // MARK: - Main Menu (Enables ⌘C / ⌘V / ⌘X / ⌘A / ⌘W in Settings TextFields)

    private func installMainMenuForShortcuts() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: Brand.name)
        let settingsMenuItem = NSMenuItem(title: "设置…", action: #selector(menuOpenSettings), keyEquivalent: ",")
        settingsMenuItem.target = self
        appMenu.addItem(settingsMenuItem)
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "隐藏 \(Brand.name)", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "退出 \(Brand.name)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "编辑")
        editMenu.addItem(withTitle: "撤销", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = editMenu.addItem(withTitle: "重做", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "拷贝", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "窗口")
        windowMenu.addItem(withTitle: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenu.addItem(withTitle: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)

        NSApp.mainMenu = mainMenu
        NSApp.windowsMenu = windowMenu
    }

    // MARK: - Wiring

    private func wireCallbacks() {
        engine.hasVisibleSwiftUI = { [weak self] in
            guard let self else { return false }
            return self.popover.isShown || self.overlays.hasVisibleOverlayOrSettings
        }
        engine.onStatusNeedsUpdate = { [weak self] in
            self?.updateStatusItemAppearance()
        }
        engine.onRestOverlaySync = { [weak self] session, settings in
            self?.overlays.syncRestOverlay(session: session, settings: settings)
        }
        engine.onPreBreakSync = { [weak self] notice, settings in
            self?.overlays.syncPreBreakNotice(notice, settings: settings)
        }
        engine.onPresentCheckinOverlay = { [weak self] in
            self?.overlays.presentCheckinOverlay()
        }
        engine.onDismissCheckinOverlay = { [weak self] in
            self?.overlays.dismissCheckinOverlays()
        }
        engine.onOpenSettings = { [weak self] tab in
            self?.overlays.openSettings(tab: tab)
        }
        engine.onRequestImportBackup = { [weak self] in
            self?.runBackupImportPanel()
        }
    }

    private func runBackupImportPanel() {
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
        }
    }

    // MARK: - Status Item, Popover & Right-Click Menu

    private func setupStatusItemAndPopover() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = MenuBarIconRenderer.icon(style: engine.settings.menuBarIconStyle, state: .normal(step: 0))
            button.imagePosition = .imageLeading
            button.font = NSFont.monospacedDigitSystemFont(ofSize: 12.5, weight: .regular)
            button.target = self
            button.action = #selector(handleStatusItemClick(_:))
            // Respond immediately on mouse-down (like native Control Center) for 0ms perceived lag
            button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        }

        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = false
        popover.delegate = self

        rightClickMenu = buildRightClickMenu()
        moreMenu = buildMoreMenu()
    }

    private func ensurePopoverHostingController() -> NSHostingController<MenuBarPopoverView> {
        if let existing = popoverHostingController { return existing }
        let hosting = NSHostingController(
            rootView: MenuBarPopoverView(
                engine: engine,
                onOpenSettings: { [weak self] tab in
                    self?.overlays.openSettings(tab: tab)
                },
                onDismissPopover: { [weak self] in
                    self?.popover.performClose(nil)
                },
                onShowMoreMenu: { [weak self] in
                    self?.showPopoverMoreMenu()
                }
            )
        )
        hosting.sizingOptions = []
        let exactSize = NSSize(width: 358, height: max(318, ceil(hosting.view.fittingSize.height)))
        popover.contentSize = exactSize
        hosting.view.frame = NSRect(origin: .zero, size: exactSize)
        popoverHostingController = hosting
        popover.contentViewController = hosting
        return hosting
    }

    func popoverWillShow(_ notification: Notification) {
        idleReclaimWork?.cancel()
        removeGlobalClickMonitor()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                if self?.popover.isShown == true {
                    self?.popover.performClose(nil)
                }
            }
        }
        engine.rescheduleTick()
    }

    func popoverDidClose(_ notification: Notification) {
        removeGlobalClickMonitor()
        popover.contentViewController = nil
        popoverHostingController = nil
        engine.rescheduleTick()
        scheduleIdleReclaim(after: 4.0)
    }

    @objc private func handleStatusItemClick(_ sender: Any?) {
        guard let event = NSApp.currentEvent, let button = statusItem.button else { return }
        if event.type == .rightMouseDown || event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            if popover.isShown { popover.performClose(nil) }
            refreshRightClickMenuState()
            statusItem.menu = rightClickMenu
            button.performClick(nil)
            statusItem.menu = nil
        } else {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                engine.syncNowForUI()
                _ = ensurePopoverHostingController()
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            }
        }
    }

    private func buildMoreMenu() -> NSMenu {
        let menu = NSMenu(title: "更多")

        let pauseSub = NSMenu(title: "暂停选项")
        let pAll = NSMenuItem(title: "暂停所有计时", action: #selector(menuPauseIndefinitely), keyEquivalent: "")
        pAll.target = self
        pauseSub.addItem(pAll)
        let p30 = NSMenuItem(title: "暂停 30 分钟", action: #selector(menuPause30), keyEquivalent: "")
        p30.target = self
        pauseSub.addItem(p30)
        let p60 = NSMenuItem(title: "暂停 1 小时", action: #selector(menuPause60), keyEquivalent: "")
        p60.target = self
        pauseSub.addItem(p60)
        let pToday = NSMenuItem(title: "今天不再提醒", action: #selector(menuPauseToday), keyEquivalent: "")
        pToday.target = self
        pauseSub.addItem(pToday)
        pauseSub.addItem(.separator())
        let resume = NSMenuItem(title: "继续计时", action: #selector(menuResume), keyEquivalent: "")
        resume.target = self
        pauseSub.addItem(resume)
        let pauseItem = NSMenuItem(title: "暂停选项", action: nil, keyEquivalent: "")
        pauseItem.submenu = pauseSub
        menu.addItem(pauseItem)

        let rhythmSub = NSMenu(title: "快速节奏")
        for (title, sel) in [
            ("20-20-20 护眼", #selector(menuRhythm202020)),
            ("番茄钟 25 / 5", #selector(menuRhythmPomodoro)),
            ("调试模式 10 秒", #selector(menuRhythmDebug))
        ] {
            let item = NSMenuItem(title: title, action: sel, keyEquivalent: "")
            item.target = self
            rhythmSub.addItem(item)
        }
        let rhythmItem = NSMenuItem(title: "快速节奏", action: nil, keyEquivalent: "")
        rhythmItem.submenu = rhythmSub
        menu.addItem(rhythmItem)

        menu.addItem(.separator())

        let previewExercise = NSMenuItem(title: "做眼保健操", action: #selector(menuStartEyeExercise), keyEquivalent: "")
        previewExercise.target = self
        menu.addItem(previewExercise)

        let previewCheckin = NSMenuItem(title: "预览打卡提醒页", action: #selector(menuPreviewCheckin), keyEquivalent: "")
        previewCheckin.target = self
        menu.addItem(previewCheckin)

        let emergency = NSMenuItem(title: "应急关闭浮层", action: #selector(menuEmergencyClose), keyEquivalent: "")
        emergency.target = self
        menu.addItem(emergency)

        menu.addItem(.separator())

        let diag = NSMenuItem(title: "复制精简诊断", action: #selector(menuCopyDiagnostics), keyEquivalent: "")
        diag.target = self
        menu.addItem(diag)

        let upd = NSMenuItem(title: "检查更新…", action: #selector(menuCheckUpdates), keyEquivalent: "")
        upd.target = self
        menu.addItem(upd)

        return menu
    }

    private func showPopoverMoreMenu() {
        guard let view = popoverHostingController?.view else { return }
        let point = NSPoint(x: view.bounds.maxX - 96, y: 28)
        moreMenu.popUp(positioning: nil, at: point, in: view)
    }

    @objc private func menuPauseIndefinitely() { engine.pauseIndefinitely() }
    @objc private func menuPause30() { engine.pause(for: 30 * 60) }
    @objc private func menuPause60() { engine.pause(for: 60 * 60) }
    @objc private func menuPauseToday() { engine.pauseToday() }
    @objc private func menuResume() { engine.resumeFromPause() }
    @objc private func menuRhythm202020() { engine.applyQuickRhythm("202020") }
    @objc private func menuRhythmPomodoro() { engine.applyQuickRhythm("pomodoro") }
    @objc private func menuRhythmDebug() { engine.applyQuickRhythm("debug") }
    @objc private func menuStartEyeExercise() {
        popover.performClose(nil)
        engine.beginRest(kind: .eyeExercise)
    }
    @objc private func menuPreviewCheckin() {
        popover.performClose(nil)
        engine.presentCheckinOverlay(markToday: false)
    }
    @objc private func menuEmergencyClose() { engine.emergencyCloseOverlays() }
    @objc private func menuCopyDiagnostics() { engine.copyDiagnosticsToPasteboard() }
    @objc private func menuCheckUpdates() { engine.checkForUpdates() }

    private func buildRightClickMenu() -> NSMenu {
        let menu = NSMenu(title: Brand.name)

        let eyeNow = NSMenuItem(title: "立即眼睛休息", action: #selector(menuStartEyeRest), keyEquivalent: "")
        eyeNow.target = self
        menu.addItem(eyeNow)

        let standNow = NSMenuItem(title: "立即站立活动", action: #selector(menuStartStandRest), keyEquivalent: "")
        standNow.target = self
        menu.addItem(standNow)

        let exerciseNow = NSMenuItem(title: "做眼保健操", action: #selector(menuStartEyeExercise), keyEquivalent: "")
        exerciseNow.target = self
        menu.addItem(exerciseNow)

        menu.addItem(.separator())

        let pauseToggle = NSMenuItem(title: "暂停所有计时", action: #selector(menuTogglePause), keyEquivalent: "p")
        pauseToggle.tag = 200
        pauseToggle.target = self
        menu.addItem(pauseToggle)

        let pause30Item = NSMenuItem(title: "暂停 30 分钟", action: #selector(menuPause30), keyEquivalent: "")
        pause30Item.tag = 201
        pause30Item.target = self
        menu.addItem(pause30Item)

        let focusToggle = NSMenuItem(title: "工作模式：轻打扰", action: #selector(menuToggleFocus), keyEquivalent: "")
        focusToggle.tag = 202
        focusToggle.target = self
        menu.addItem(focusToggle)

        menu.addItem(.separator())

        let settings = NSMenuItem(title: "打开设置…", action: #selector(menuOpenSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let quit = NSMenuItem(title: "退出 \(Brand.name)", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)

        return menu
    }

    private func refreshRightClickMenuState() {
        if let pauseToggleItem = rightClickMenu.item(withTag: 200) {
            pauseToggleItem.title = engine.isPaused ? "继续计时" : "暂停所有计时"
        }
        if let pause30Item = rightClickMenu.item(withTag: 201) {
            pause30Item.isHidden = engine.isPaused
        }
        if let focusItem = rightClickMenu.item(withTag: 202) {
            focusItem.state = engine.manualFocusMode ? .on : .off
        }
    }

    @objc private func menuStartEyeRest() { engine.beginRest(kind: .eye) }
    @objc private func menuStartStandRest() { engine.beginRest(kind: .stand) }
    @objc private func menuTogglePause() { engine.togglePause() }
    @objc private func menuToggleFocus() { engine.toggleManualFocusMode() }
    @objc private func menuOpenSettings() { overlays.openSettings(tab: .overview) }

    // MARK: - Status Bar Appearance

    private func updateStatusItemAppearance() {
        guard let button = statusItem?.button else { return }
        let s = engine.settings

        let iconState: MenuBarIconRenderer.VisualState
        if engine.isPaused || engine.automationDecision.isAutoPause {
            iconState = .paused
        } else if engine.isIdle {
            iconState = .idle
        } else if let rest = engine.activeRest {
            iconState = .resting(rest.kind)
        } else if engine.automationDecision.isLightDistraction {
            iconState = .lightDistraction
        } else {
            let quantized = s.menuBarIconStyle == .ring
                ? Int((engine.eyeProgress * 24.0).rounded())
                : 16
            iconState = .normal(step: max(0, min(24, quantized)))
        }

        if lastIconStyle != s.menuBarIconStyle || lastIconState != iconState {
            lastIconStyle = s.menuBarIconStyle
            lastIconState = iconState
            button.image = MenuBarIconRenderer.icon(style: s.menuBarIconStyle, state: iconState)
        }

        let tooltip = "\(Brand.name) · \(engine.statusHeadline)"
        if s.menuBarMode == .compact {
            if lastStatusTitle != "" {
                lastStatusTitle = ""
                button.title = ""
            }
            if lastStatusTooltip != tooltip {
                lastStatusTooltip = tooltip
                button.toolTip = tooltip
            }
            return
        }

        let eyeRem = engine.eyeDisplayRemaining
        let standRem = engine.standDisplayRemaining
        let eyeText = s.eyeEnabled ? TimeFormatting.formatDuration(eyeRem) : "关"
        let standText = s.standEnabled ? TimeFormatting.formatDuration(standRem) : "关"

        var title: String
        if engine.isPaused {
            title = " 暂停"
        } else if engine.isIdle {
            title = " 空闲"
        } else if engine.automationDecision.isAutoPause {
            title = " \(engine.automationDecision.badge ?? "暂停")"
        } else {
            switch s.menuBarMode {
            case .both:
                title = " 眼 \(eyeText) 站 \(standText)"
            case .eye:
                title = " 眼 \(eyeText)"
            case .stand:
                title = " 站 \(standText)"
            case .compact:
                title = ""
            case .smart:
                if engine.activeRest?.kind == .eye {
                    title = " 眼休 \(TimeFormatting.formatMenuBarShort(eyeRem))"
                } else if engine.activeRest?.kind == .eyeExercise, let rest = engine.activeRest {
                    title = " 眼操 \(TimeFormatting.formatMenuBarShort(engine.remaining(until: rest.endsAt)))"
                } else if engine.activeRest?.kind == .stand {
                    title = " 站立 \(TimeFormatting.formatMenuBarShort(standRem))"
                } else if s.eyeEnabled && eyeRem <= 5 * 60 {
                    title = " 眼 \(TimeFormatting.formatMenuBarShort(eyeRem))"
                } else if s.standEnabled && standRem <= 5 * 60 {
                    title = " 站 \(TimeFormatting.formatMenuBarShort(standRem))"
                } else if s.eyeEnabled && s.standEnabled {
                    let phase = (Int(Date().timeIntervalSince1970) / 20) % 2
                    title = phase == 0
                        ? " 眼 \(TimeFormatting.formatMenuBarShort(eyeRem))"
                        : " 站 \(TimeFormatting.formatMenuBarShort(standRem))"
                } else if s.eyeEnabled {
                    title = " 眼 \(TimeFormatting.formatMenuBarShort(eyeRem))"
                } else if s.standEnabled {
                    title = " 站 \(TimeFormatting.formatMenuBarShort(standRem))"
                } else {
                    title = " 关"
                }
            }
        }

        if engine.automationDecision.isLightDistraction, let badge = engine.automationDecision.badge, !title.isEmpty {
            title = " \(badge)\(title)"
        }

        if lastStatusTitle != title {
            lastStatusTitle = title
            button.title = title
        }
        if lastStatusTooltip != tooltip {
            lastStatusTooltip = tooltip
            button.toolTip = tooltip
        }
    }

    // MARK: - Notifications & External Events (URL Scheme + Distributed Notification)

    private func setupNotifications() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        Task {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    private func setupExternalEvents() {
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleDistributedOpenSettings(_:)),
            name: Brand.openSettingsDistributedNotification,
            object: nil
        )

        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    @objc private func handleDistributedOpenSettings(_ notification: Notification) {
        overlays.openSettings(tab: .overview)
    }

    @objc private func handleGetURLEvent(_ event: NSAppleEventDescriptor, withReplyEvent replyEvent: NSAppleEventDescriptor) {
        guard let urlString = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue,
              let url = URL(string: urlString) else { return }
        engine.handleAutomationURL(url)
    }
}
