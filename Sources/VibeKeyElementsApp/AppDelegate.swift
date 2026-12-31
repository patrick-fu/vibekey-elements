import AppKit
import ApplicationServices
import Foundation
import Sparkle
import VibeKeyCore
import VibeKeyElementsUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, SPUStandardUserDriverDelegate {
    private let processStartedAt = Date()
    private var strings: VibeKeyStrings { VibeKeyStrings.current }
    private let permissionRecovery = PermissionRecoveryCoordinator()
    private lazy var inputDispatcher = VibeKeyInputDispatcher { [weak self] trigger in
        self?.handleInputTrigger(trigger)
    }

    private var updaterController: SPUStandardUpdaterController?
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private var settingsVC: VibeKeyPopoverViewController?
    private var flashTimer: Timer?
    private var statusUpdateScheduled = false
    private var workspaceObservers: [NSObjectProtocol] = []
    private var isHIDRecoveryWaiting = false
    private var isHostSuspended = false

    private var config = VibeKeyConfiguration()
    private var currentSnapshot = VibeKeyDeviceInfoSnapshot()

    func applicationDidFinishLaunching(_ notification: Notification) {
        self.updaterController = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: self)
        loadConfiguration()
        VibeKeyHIDManager.shared.eventLogger = VibeKeyFileLogger()
        VibeKeyHIDManager.shared.eventLogger?.log(
            "app.launched",
            fields: [
                "accessibility": ActionPerformer.hasAccessibilityPermission() ? "granted" : "denied",
                "inputMonitoring": VibeKeyPermissionCenter.live.statusProvider(.inputMonitoring).rawValue,
                "longConnectedMode": String(config.longConnectedMode)
            ]
        )
        setupStatusItem()
        setupPopover()
        setupHIDListeners()
        setupWorkspaceObservers()
        promptForAccessibilityIfMissing()
        startLaunchPermissionRecoveryIfNeeded()
        startHIDWhenAuthorized()
        permissionRecovery.updateProbeTimer()
        permissionRecovery.probeForFreshPermissionsIfNeeded()
    }

    func applicationWillTerminate(_ notification: Notification) {
        workspaceObservers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        workspaceObservers.removeAll()
        inputDispatcher.cancelAll()
        ActionPerformer.releaseAllHolds(synchronous: true)
        permissionRecovery.stop()
        VibeKeyHIDManager.shared.stop()
    }

    @objc private func runPermissionCheckFromMenu() {
        settingsVC?.startPermissionFlow()
    }

    private func promptForAccessibilityIfMissing() {
        guard !ActionPerformer.hasAccessibilityPermission() else { return }
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    private func inputMonitoringStatus() -> VibeKeyPermissionStatus {
        VibeKeyPermissionCenter.live.statusProvider(.inputMonitoring)
    }

    private func startLaunchPermissionRecoveryIfNeeded() {
        let missing = VibeKeyPermission.allCases.filter {
            VibeKeyPermissionCenter.live.statusProvider($0) != .granted
        }
        guard !missing.isEmpty else { return }

        VibeKeyHIDManager.shared.eventLogger?.log("permission.recovery.started", fields: [
            "reason": "launch",
            "missing": missing.map(\.rawValue).sorted().joined(separator: ",")
        ])
        settingsVC?.startPermissionFlow()
    }

    private func startHIDWhenAuthorized(openRetryAttempt: Int = 0) {
        let status = inputMonitoringStatus()
        VibeKeyHIDManager.shared.eventLogger?.log("hid.permission.preflight", fields: [
            "attempt": String(openRetryAttempt),
            "status": status.rawValue
        ])

        // TCC may hard-deny ListenEvent on first launch without presenting a
        // prompt. The permission flow owns denied/undetermined recovery: it
        // opens the exact pane and keeps polling until the state changes.
        guard status == .granted else {
            VibeKeyHIDManager.shared.eventLogger?.log("hid.permission.\(status.rawValue)", fields: [
                "status": status.rawValue,
                "recoveryOwner": "permissionCenter"
            ])
            return
        }

        // Permission polling can call this repeatedly; keep one shared recovery
        // chain so open-failure retries cannot run in parallel.
        guard !isHIDRecoveryWaiting else { return }
        isHIDRecoveryWaiting = true
        VibeKeyHIDManager.shared.start()

        // TCC can report granted while the first device open is still denied
        // after a replaced bundle. Limit retries so a persistent IOReturn
        // cannot make the menu bar process rebuild HIDManager forever.
        if !VibeKeyHIDManager.shared.isStarted, openRetryAttempt < 4 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                self?.isHIDRecoveryWaiting = false
                self?.startHIDWhenAuthorized(openRetryAttempt: openRetryAttempt + 1)
            }
        } else {
            isHIDRecoveryWaiting = false
        }
    }

    private nonisolated static func onMain(_ work: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated(work)
        } else {
            DispatchQueue.main.async {
                MainActor.assumeIsolated(work)
            }
        }
    }

    private func setupWorkspaceObservers() {
        let center = NSWorkspace.shared.notificationCenter
        workspaceObservers.append(center.addObserver(
            forName: NSWorkspace.willSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Self.onMain {
                self?.isHostSuspended = true
                self?.inputDispatcher.cancelAll()
                ActionPerformer.releaseAllHolds()
                VibeKeyHIDManager.shared.hostWillSleep()
            }
        })

        workspaceObservers.append(center.addObserver(
            forName: NSWorkspace.willPowerOffNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Self.onMain {
                self?.isHostSuspended = true
                self?.inputDispatcher.cancelAll()
                ActionPerformer.releaseAllHolds()
                VibeKeyHIDManager.shared.hostWillSleep()
            }
        })

        workspaceObservers.append(center.addObserver(
            forName: NSWorkspace.screensDidSleepNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Self.onMain {
                self?.logDisplayLifecycle("display.sleep")
            }
        })

        workspaceObservers.append(center.addObserver(
            forName: NSWorkspace.screensDidWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Self.onMain {
                self?.logDisplayLifecycle("display.wake")
            }
        })

        workspaceObservers.append(center.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Self.onMain {
                self?.isHostSuspended = false
                VibeKeyHIDManager.shared.hostDidWake()
            }
        })
    }

    private func logDisplayLifecycle(_ event: String) {
        let snapshot = currentSnapshot
        VibeKeyHIDManager.shared.eventLogger?.log(event, fields: [
            "battery": snapshot.battery.map { "\($0.percent)%\($0.isCharging ? "+charging" : "")" } ?? "unknown",
            "connected": String(snapshot.isConnected),
            "deviceOn": snapshot.isDeviceOn.map(String.init) ?? "unknown",
            "hidPowerSaving": String(VibeKeyHIDManager.shared.isPowerSaving),
            "processUptimeSeconds": String(
                Int(Date().timeIntervalSince(processStartedAt))
            )
        ])
    }

    private func loadConfiguration() {
        if let saved = try? VibeKeyConfigurationFile.load() {
            config = saved
        } else if let data = UserDefaults.standard.data(forKey: "VibeKeyElementsConfig"),
                  let saved = try? JSONDecoder().decode(VibeKeyConfiguration.self, from: data) {
            config = saved
        }
        VibeKeyHIDManager.shared.standbyTimeoutSeconds = TimeInterval(config.standbySeconds)
        VibeKeyHIDManager.shared.setLongConnectedMode(config.longConnectedMode)
    }

    private func saveConfiguration() {
        try? VibeKeyConfigurationFile.save(config)
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: "VibeKeyElementsConfig")
        }
    }

    private func cancelInputs() {
        VibeKeyHIDManager.shared.discardQueuedInput()
        inputDispatcher.cancelAll()
        ActionPerformer.releaseAllHolds()
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(handleStatusItemClicked(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        self.statusItem = item
        scheduleStatusUpdate()
    }

    private func scheduleStatusUpdate() {
        guard !statusUpdateScheduled else { return }
        statusUpdateScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.statusUpdateScheduled = false
            if self.flashTimer?.isValid != true { self.updateStatusItemDisplay() }
        }
    }

    private func setupPopover() {
        popover.behavior = .transient
        popover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let vc = VibeKeyPopoverViewController(
            config: config,
            snapshot: currentSnapshot,
            isPowerSaving: VibeKeyHIDManager.shared.isPowerSaving,
            strings: strings,
            languagePreference: VibeKeyLocalization.preferredLanguage()
        )
        vc.onConnectionModeChanged = { enabled in
            VibeKeyHIDManager.shared.setLongConnectedMode(enabled)
        }
        vc.onPreferredSizeChanged = { [weak self] size in
            guard let self, self.popover.isShown else { return }
            self.popover.contentSize = size
        }
        vc.onLanguageChanged = { [weak self] preference in
            self?.applyLanguagePreference(preference)
        }
        vc.onConfigurationChanged = { [weak self] newConfig in
            guard let self = self else { return }
            self.cancelInputs()
            self.config = newConfig
            self.saveConfiguration()
        }
        vc.onRefreshRequested = {
            VibeKeyHIDManager.shared.refreshDeviceInfo()
        }
        vc.onTestChanged = { [weak self] in self?.cancelInputs() }
        vc.onSubmit = { setting, completion in
            VibeKeyHIDManager.shared.submit(setting, completion: completion)
        }
        vc.onPermissionsUpdated = { [weak self] reports in
            guard let self else { return }
            let fields = Dictionary(uniqueKeysWithValues: reports.map {
                ($0.permission.rawValue, $0.status.rawValue)
            })
            VibeKeyHIDManager.shared.eventLogger?.log("permissions.updated", fields: fields)
            if reports.allSatisfy({ $0.status == .granted }) {
                self.startHIDWhenAuthorized()
            }
            self.permissionRecovery.updateProbeTimer()
        }
        vc.onCheckUpdatesRequested = { [weak self] in
            self?.handleCheckForUpdates()
        }
        vc.onQuitRequested = {
            NSApplication.shared.terminate(nil)
        }

        settingsVC = vc
    }

    @objc private func handleStatusItemClicked(_ sender: NSStatusBarButton) {
        let currentEvent = NSApp.currentEvent
        if currentEvent?.type == .rightMouseUp {
            showContextMenu()
            return
        }

        guard let button = statusItem?.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            if !VibeKeyHIDManager.shared.isPowerSaving {
                VibeKeyHIDManager.shared.refreshDeviceInfo()
            }
            showPopover(relativeTo: button)
        }
    }

    private func showPopover(relativeTo button: NSStatusBarButton) {
        guard let settingsVC else { return }
        settingsVC.updateState(config: config, snapshot: currentSnapshot, isPowerSaving: VibeKeyHIDManager.shared.isPowerSaving)
        let hadLoadedView = settingsVC.isViewLoaded
        // Detach before re-showing so AppKit discards the last-closed popover frame size.
        popover.contentViewController = nil
        _ = settingsVC.view
        if hadLoadedView {
            settingsVC.showHome()
        }
        popover.contentViewController = settingsVC
        popover.contentSize = settingsVC.preferredContentSize
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        if popover.contentSize != settingsVC.preferredContentSize {
            popover.contentSize = settingsVC.preferredContentSize
        }
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    private func showContextMenu() {
        guard let button = statusItem?.button else { return }
        let menu = NSMenu()
        let presentation = VibeKeyDevicePresentation(
            snapshot: currentSnapshot,
            isLocalPowerSaving: VibeKeyHIDManager.shared.isPowerSaving,
            strings: strings
        )

        // 1. Device Info Header
        let headerItem = NSMenuItem(title: presentation.menuStatusTitle, action: nil, keyEquivalent: "")
        headerItem.isEnabled = false
        menu.addItem(headerItem)

        if let fwTitle = presentation.menuFirmwareTitle {
            let fwItem = NSMenuItem(title: fwTitle, action: nil, keyEquivalent: "")
            fwItem.isEnabled = false
            menu.addItem(fwItem)
        }
        if let snTitle = presentation.menuSerialTitle {
            let snItem = NSMenuItem(title: snTitle, action: nil, keyEquivalent: "")
            snItem.isEnabled = false
            menu.addItem(snItem)
        }
        if let batteryTitle = presentation.menuBatteryTitle {
            let batteryItem = NSMenuItem(title: batteryTitle, action: nil, keyEquivalent: "")
            batteryItem.isEnabled = false
            menu.addItem(batteryItem)
        }

        menu.addItem(NSMenuItem.separator())

        // 2. Open Settings Window & Sparkle Updates
        menu.addItem(NSMenuItem(title: strings[.menuOpenPanel], action: #selector(handleOpenPopover), keyEquivalent: ","))
        let permissionItem = NSMenuItem(title: strings[.menuCheckPermissions], action: #selector(runPermissionCheckFromMenu), keyEquivalent: "")
        permissionItem.target = self
        menu.addItem(permissionItem)
        let updateMenuItem = NSMenuItem(title: strings[.buttonCheckUpdates], action: #selector(handleCheckForUpdates), keyEquivalent: "")
        updateMenuItem.target = self
        menu.addItem(updateMenuItem)

        let languageMenu = NSMenu()
        let currentPreference = VibeKeyLocalization.preferredLanguage()
        let systemLangItem = NSMenuItem(title: strings[.languageSystem], action: #selector(handleSetLanguage(_:)), keyEquivalent: "")
        systemLangItem.target = self
        systemLangItem.representedObject = nil
        systemLangItem.state = currentPreference == nil ? .on : .off
        languageMenu.addItem(systemLangItem)
        languageMenu.addItem(NSMenuItem.separator())
        for language in VibeKeyLanguage.allCases {
            let item = NSMenuItem(title: language.nativeName, action: #selector(handleSetLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = language
            item.state = currentPreference == language ? .on : .off
            languageMenu.addItem(item)
        }
        let languageParent = NSMenuItem(title: strings[.language], action: nil, keyEquivalent: "")
        languageParent.submenu = languageMenu
        menu.addItem(languageParent)

        menu.addItem(NSMenuItem.separator())

        // 3. Key Mappings with explicit current Checkmarks
        let keysMenu = NSMenu()
        let controls: [InputControl] = [.topButton, .middleButton, .bottomButton, .knobLeft, .knobRight, .knobPress]
        for control in controls {
            let sub = NSMenu()
            let currentAction = config.action(for: control)
            for preset in PresetAction.allCases {
                let item = NSMenuItem(title: preset.displayName(in: strings.language), action: #selector(handleMenuSetKeyAction(_:)), keyEquivalent: "")
                item.representedObject = (control, preset)
                item.state = (preset.actionConfig == currentAction) ? .on : .off
                sub.addItem(item)
            }
            let parent = NSMenuItem(title: control.displayName(in: strings.language), action: nil, keyEquivalent: "")
            parent.submenu = sub
            keysMenu.addItem(parent)
        }
        let keysParent = NSMenuItem(title: strings[.menuKeyMapping], action: nil, keyEquivalent: "")
        keysParent.submenu = keysMenu
        menu.addItem(keysParent)

        if settingsVC?.canSubmit == true {
            addDeviceMenuItems(to: menu)
        }

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: strings[.menuQuitApp], action: #selector(handleQuit), keyEquivalent: "q"))
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }

    private func addDeviceMenuItems(to menu: NSMenu) {
        let nrMenu = NSMenu()
        for option in VibeKeyHardwareOptions.noiseReductionLevels {
            let item = NSMenuItem(title: strings[option.shortTitleKey], action: #selector(handleSetNR(_:)), keyEquivalent: "")
            item.tag = Int(option.level)
            item.state = (currentSnapshot.micNoiseReduction == option.level) ? .on : .off
            nrMenu.addItem(item)
        }
        let nrParent = NSMenuItem(title: strings[.menuNoiseReduction], action: nil, keyEquivalent: "")
        nrParent.submenu = nrMenu
        if currentSnapshot.micEnabled != false { menu.addItem(nrParent) }

        // 5. Mic Enable
        let micMenu = NSMenu()
        let micOnItem = NSMenuItem(title: strings[.micShortOnDefault], action: #selector(handleSetMicEnableMenu(_:)), keyEquivalent: "")
        micOnItem.tag = 1
        micOnItem.state = currentSnapshot.micEnabled == true ? .on : .off
        micMenu.addItem(micOnItem)

        let micOffItem = NSMenuItem(title: strings[.micShortOff], action: #selector(handleSetMicEnableMenu(_:)), keyEquivalent: "")
        micOffItem.tag = 0
        micOffItem.state = currentSnapshot.micEnabled == false ? .on : .off
        micMenu.addItem(micOffItem)

        let micParent = NSMenuItem(title: strings[.menuMicrophone], action: nil, keyEquivalent: "")
        micParent.submenu = micMenu
        if currentSnapshot.micEnabled != nil { menu.addItem(micParent) }

        // 6. LED Illumination
        let ledMenu = NSMenu()
        for mode in LEDMode.allCases {
            let item = NSMenuItem(title: mode.displayName(in: strings.language), action: #selector(handleSetLED(_:)), keyEquivalent: "")
            item.representedObject = mode
            item.state = (config.ledMode == mode) ? .on : .off
            ledMenu.addItem(item)
        }
        let ledParent = NSMenuItem(title: strings[.menuLEDMode], action: nil, keyEquivalent: "")
        ledParent.submenu = ledMenu
        menu.addItem(ledParent)
    }

    @objc private func handleOpenPopover() {
        guard let button = statusItem?.button else { return }
        VibeKeyHIDManager.shared.refreshDeviceInfo()
        showPopover(relativeTo: button)
    }

    @objc private func handleMenuSetKeyAction(_ sender: NSMenuItem) {
        guard let (control, preset) = sender.representedObject as? (InputControl, PresetAction) else { return }
        cancelInputs()
        config.setAction(preset.actionConfig, for: control)
        saveConfiguration()
        settingsVC?.updateState(config: config, snapshot: currentSnapshot, isPowerSaving: VibeKeyHIDManager.shared.isPowerSaving)
    }

    @objc private func handleSetNR(_ sender: NSMenuItem) {
        settingsVC?.submit(.noiseReduction(UInt8(sender.tag)))
    }

    @objc private func handleSetMicEnableMenu(_ sender: NSMenuItem) {
        settingsVC?.submit(.microphone(sender.tag == 1))
    }

    @objc private func handleSetLED(_ sender: NSMenuItem) {
        guard let mode = sender.representedObject as? LEDMode else { return }
        settingsVC?.submit(.led(mode))
    }

    @objc private func handleCheckForUpdates() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        updaterController?.checkForUpdates(nil)
    }

    private func updateStatusItemDisplay(overrideText: String? = nil) {
        guard let button = statusItem?.button else { return }
        let presentation = VibeKeyDevicePresentation(
            snapshot: currentSnapshot,
            isLocalPowerSaving: VibeKeyHIDManager.shared.isPowerSaving,
            strings: strings
        )

        let online = currentSnapshot.isConnected && !currentSnapshot.receiverOnly
            && currentSnapshot.isDeviceOn != false && !VibeKeyHIDManager.shared.isPowerSaving
        if let icon = NSImage(named: online ? "VibeKeyTemplate" : "VibeKeyOfflineTemplate")
            ?? NSImage(systemSymbolName: presentation.statusItemSymbolName, accessibilityDescription: "VibeKey") {
            icon.isTemplate = true
            icon.accessibilityDescription = "VibeKey"
            button.setAccessibilityLabel("VibeKey")
            button.image = icon
            button.imagePosition = .imageLeft
        }

        // 2. Clear key flash feedback
        if let override = overrideText {
            button.attributedTitle = NSAttributedString(
                string: " \(override)",
                attributes: [
                    .font: NSFont.monospacedSystemFont(ofSize: 12.0, weight: .bold),
                    .foregroundColor: NSColor.controlAccentColor
                ]
            )
            return
        }

        button.toolTip = presentation.statusItemToolTip
        button.setAccessibilityValue(presentation.statusItemText)
        if presentation.statusItemText.isEmpty {
            button.attributedTitle = NSAttributedString(string: "")
        } else if presentation.statusItemIsMuted {
            button.attributedTitle = NSAttributedString(
                string: presentation.statusItemText,
                attributes: [
                    .font: NSFont.monospacedSystemFont(ofSize: 12.0, weight: .bold),
                    .foregroundColor: NSColor.systemGray
                ]
            )
        } else if let battery = currentSnapshot.battery {
            let value = String(battery.percent) + (strings.language == .french ? " %" : "%")
            let text = NSMutableAttributedString(string: " " + value, attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
            ])
            let symbol = online ? (battery.isCharging ? "bolt.fill" : nil) : "moon.fill"
            if let symbol, let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) {
                let badge = NSTextAttachment()
                badge.image = image
                badge.bounds = NSRect(x: 0, y: -1, width: 11, height: 11)
                text.append(NSAttributedString(string: " "))
                text.append(NSAttributedString(attachment: badge))
            }
            button.attributedTitle = text
        }
    }

    private func triggerKeyFlash(_ label: String) {
        flashTimer?.invalidate()
        updateStatusItemDisplay(overrideText: "[\(label)]")

        flashTimer = Timer.scheduledTimer(withTimeInterval: 0.35, repeats: false) { [weak self] _ in
            Self.onMain {
                self?.updateStatusItemDisplay()
            }
        }
    }

    private func setupHIDListeners() {
        VibeKeyHIDManager.shared.onDeviceInfoUpdated = { [weak self] snapshot in
            Self.onMain {
                guard let self else { return }
                if !snapshot.isConnected || snapshot.isDeviceOn == false { self.cancelInputs() }
                self.currentSnapshot = snapshot
                self.scheduleStatusUpdate()
                self.settingsVC?.updateState(config: self.config, snapshot: snapshot, isPowerSaving: VibeKeyHIDManager.shared.isPowerSaving)
            }
        }

        VibeKeyHIDManager.shared.onEventReceived = { [weak self] control, phase in
            Self.onMain {
                guard let self else { return }
                guard !self.isHostSuspended, self.currentSnapshot.isConnected else { return }
                if let panel = self.settingsVC, panel.isTesting {
                    panel.tryPress(control, phase)
                } else {
                    if self.popover.isShown {
                        self.settingsVC?.observePhysicalPress(control, phase)
                    }
                    self.inputDispatcher.handle(control: control, phase: phase, configuration: self.config)
                }
            }
        }
    }

    private func handleInputTrigger(_ trigger: VibeKeyInputTrigger) {
        if popover.isShown {
            settingsVC?.observePhysicalTrigger(trigger)
        }
        switch trigger {
        case let .shortPress(control, action):
            triggerKeyFlash(control.displayLabel)
            VibeKeyHIDManager.shared.eventLogger?.log(
                "action.triggered",
                fields: ["control": control.rawValue, "longPress": "false"]
            )
            ActionPerformer.perform(action)

        case let .longPressTap(control, action):
            triggerKeyFlash(strings.longPressFlashLabel(control.displayLabel))
            VibeKeyHIDManager.shared.eventLogger?.log(
                "action.triggered",
                fields: ["control": control.rawValue, "longPress": "true"]
            )
            ActionPerformer.perform(action)

        case let .longPressHoldBegin(control, action):
            triggerKeyFlash(strings.longPressFlashLabel(control.displayLabel))
            VibeKeyHIDManager.shared.eventLogger?.log(
                "action.triggered",
                fields: ["control": control.rawValue, "longPress": "true", "hold": "true"]
            )
            ActionPerformer.beginHold(action)

        case let .longPressHoldEnd(_, action):
            ActionPerformer.endHold(action)
        }
    }

    private func applyLanguagePreference(_ preference: VibeKeyLanguage?) {
        let active = VibeKeyLocalization.setPreferredLanguage(preference)
        settingsVC?.applyLanguage(VibeKeyStrings(language: active), preference: preference)
        if let settingsVC, popover.isShown {
            popover.contentSize = settingsVC.preferredContentSize
        }
        updateStatusItemDisplay()
    }

    @objc private func handleSetLanguage(_ sender: NSMenuItem) {
        applyLanguagePreference(sender.representedObject as? VibeKeyLanguage)
    }

    @objc private func handleQuit() {
        NSApplication.shared.terminate(nil)
    }

    nonisolated var supportsGentleScheduledUpdateReminders: Bool {
        return true
    }

    nonisolated func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        Self.onMain {
            NSApplication.shared.activate(ignoringOtherApps: true)
        }
    }
}
