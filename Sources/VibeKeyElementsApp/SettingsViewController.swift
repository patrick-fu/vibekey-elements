import AppKit
import VibeKeyCore

final class SettingsViewController: NSViewController {
    enum Screen { case home, settings, editor, confirmation, hardwareConfirmation }
    var onConfigurationChanged: ((VibeKeyConfiguration) -> Void)?
    var onRefreshRequested: (() -> Void)?
    var onCheckUpdatesRequested: (() -> Void)?
    var onQuitRequested: (() -> Void)?
    var onPermissionsUpdated: (([VibeKeyPermissionReport]) -> Void)?
    var onTestChanged: (() -> Void)?
    var onSubmit: ((DeviceSetting, @escaping (Bool) -> Void) -> Void)?
    var onLanguageChanged: ((VibeKeyLanguage?) -> Void)?
    private(set) var strings: VibeKeyStrings
    private(set) var languagePreference: VibeKeyLanguage?
    private(set) var config: VibeKeyConfiguration
    private(set) var currentSnapshot: VibeKeyDeviceInfoSnapshot
    private var screen: Screen = .home
    private let scroll = NSScrollView()
    private var permissionRefreshTimers: [Timer] = []
    private var permissionFlowStage: VibeKeyPermission?
    private var activationObserver: NSObjectProtocol?
    private let permissionCenter: VibeKeyPermissionCenter
    private var permissions: [VibeKeyPermissionReport]
    private var keyMonitor: Any?
    private(set) var isTesting = false
    weak var trialLabel: NSTextField?
    var trialMessage: String?
    lazy var trialDispatcher = VibeKeyInputDispatcher { [weak self] in self?.displayTest($0) }
    private var powerSaving = false
    private var pending: DeviceSetting?
    private var awaitingReadback = false
    private var timeout: Timer?
    private var writeGeneration = 0
    private var failure: L10nKey?
    var canvasFrame: NSRect { NSRect(origin: .zero, size: preferredContentSize) }

    var available: Bool {
        currentSnapshot.isConnected && !currentSnapshot.receiverOnly && currentSnapshot.isDeviceOn != false && !powerSaving
    }

    var deviceState: L10nKey {
        if !currentSnapshot.isConnected { return .stateNotConnected }
        if currentSnapshot.isDeviceOn == false { return .stateDeviceOff }
        if currentSnapshot.receiverOnly { return .receiverOnly }
        if powerSaving { return .statePowerSaving }
        return currentSnapshot.isStandby ? .stateHardwareStandby : .stateConnected
    }

    var canSubmit: Bool { available && pending == nil }

    static func preferredWidth(for language: VibeKeyLanguage) -> CGFloat {
        language == .french ? 526 : (language == .english ? 480 : 460)
    }

    init(config: VibeKeyConfiguration, snapshot: VibeKeyDeviceInfoSnapshot,
         strings: VibeKeyStrings = .current,
         languagePreference: VibeKeyLanguage? = VibeKeyLocalization.preferredLanguage(),
         permissionCenter: VibeKeyPermissionCenter = VibeKeyPermissionCenter(
            statusProvider: VibeKeyPermissionCenter.live.statusProvider,
            requestHandler: VibeKeyPermissionCenter.live.requestHandler,
            settingsOpener: { NSWorkspace.shared.open($0) }
         )) {
        self.config = config
        self.strings = strings
        self.languagePreference = languagePreference
        currentSnapshot = snapshot
        powerSaving = VibeKeyHIDManager.shared.isPowerSaving
        self.permissionCenter = permissionCenter
        permissions = permissionCenter.check()
        super.init(nibName: nil, bundle: nil)
        preferredContentSize = NSSize(width: Self.preferredWidth(for: strings.language), height: 420)
        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.refreshPermissions() }
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        if let activationObserver { NotificationCenter.default.removeObserver(activationObserver) }
        permissionRefreshTimers.forEach { $0.invalidate() }
        timeout?.invalidate()
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
    }

    override func loadView() {
        scroll.frame = canvasFrame
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.scrollerStyle = .overlay
        scroll.autohidesScrollers = true
        scroll.horizontalScrollElasticity = .none
        view = scroll
        showHome()
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        refreshPermissions()
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            guard let self, let window = self.view.window, event.window === window else { return event }
            if event.type == .keyDown && event.keyCode == 53 {
                if self.screen == .confirmation || self.screen == .hardwareConfirmation { self.showSettings() }
                else if self.screen != .home || self.isTesting { self.showHome() }
                else { return event }
                return nil
            }
            if event.type == .keyDown, let recorder = window.firstResponder as? ShortcutRecorderField,
               event.keyCode != 48 {
                recorder.keyDown(with: event)
                return nil
            }
            guard self.isTesting, event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
                  let key = Self.testKeys[event.keyCode] else { return event }
            if !event.isARepeat { self.tryPress(key, event.type == .keyDown ? .down : .up) }
            return nil
        }
    }

    override func viewWillDisappear() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        setTesting(false)
        screen = .home
        super.viewWillDisappear()
    }

    func present(_ page: PanelCanvas, screen: Screen) {
        let offset = self.screen == screen ? scroll.contentView.bounds.minY : 0
        self.screen = screen
        let contentHeight = page.y + 16
        let screenHeight = (view.window?.screen ?? NSScreen.main)?.visibleFrame.height ?? 728
        let height = min(contentHeight, 720, screenHeight - 48)
        if preferredContentSize.height != height { preferredContentSize.height = height }
        page.frame.size.height = contentHeight
        scroll.documentView = page
        page.scroll(NSPoint(x: 0, y: min(offset, max(0, page.frame.height - scroll.contentSize.height))))
    }

    func updateState(config: VibeKeyConfiguration, snapshot: VibeKeyDeviceInfoSnapshot) {
        let saving = VibeKeyHIDManager.shared.isPowerSaving
        guard self.config != config || currentSnapshot != snapshot || powerSaving != saving else { return }
        if self.config != config { trialDispatcher.cancelAll() }
        self.config = config
        currentSnapshot = snapshot
        powerSaving = saving
        if !available {
            if !snapshot.isConnected || snapshot.isDeviceOn == false { setTesting(false) }
            clearPending()
            failure = nil
        } else if let pending, awaitingReadback, pending.confirmed(by: snapshot) {
            complete(pending)
        }
        refreshPage()
    }

    func selectLanguage(_ preference: VibeKeyLanguage?) {
        if let onLanguageChanged {
            onLanguageChanged(preference)
        } else {
            let active = VibeKeyLocalization.resolve(
                preferredLanguages: Locale.preferredLanguages,
                savedLanguage: preference
            )
            applyLanguage(VibeKeyStrings(language: active), preference: preference)
        }
    }

    func applyLanguage(_ newStrings: VibeKeyStrings, preference: VibeKeyLanguage?) {
        let changed = strings != newStrings || languagePreference != preference
        strings = newStrings
        languagePreference = preference
        preferredContentSize.width = Self.preferredWidth(for: newStrings.language)
        guard changed, isViewLoaded, view.window != nil else { return }
        switch screen {
        case .home: showHome(keepTesting: true)
        case .settings, .editor, .confirmation, .hardwareConfirmation: showSettings()
        }
    }

    private func refreshPage() {
        guard isViewLoaded, view.window != nil else { return }
        switch screen {
        case .home: showHome(keepTesting: true)
        case .settings: showSettings()
        case .hardwareConfirmation where !canSubmit: showSettings()
        case .editor, .confirmation, .hardwareConfirmation: break
        }
    }

    func symbol(_ name: String) -> NSImageView {
        let image = NSImageView()
        image.image = NSImage(systemSymbolName: name, accessibilityDescription: nil)
        image.contentTintColor = .secondaryLabelColor
        return image
    }

    func backHeader(_ page: PanelCanvas, title: String) {
        let back = page.button("", 14, page.y + 16, 34, symbol: "chevron.left") { [weak self] _ in self?.showHome() }
        back.isBordered = false
        back.setAccessibilityLabel(strings[.back])
        back.toolTip = strings[.back]
        page.label(title, 50, page.y + 16, page.width - 72, size: 15, weight: .semibold)
        page.y += 36
    }

    func showHome(keepTesting: Bool = false) {
        if !keepTesting { setTesting(false) }
        let page = PanelCanvas(frame: canvasFrame)
        page.deviceIcon(at: 10)
        page.label("VibeKey Elements", 64, 24, page.width - 224, size: 15, weight: .semibold)
        let snapshot = currentSnapshot
        let status = page.label("AU05  ·  " + strings[deviceState], 64, 43, page.width - 214, size: 12, color: .secondaryLabelColor)
        if let battery = snapshot.battery, available {
            let x = 72 + ceil(status.intrinsicContentSize.width)
            let power = battery.isCharging ? "battery.100.bolt" : "battery.\(min(4, (Int(battery.percent) + 12) / 25) * 25)"
            page.add(symbol(power), x, 34, 21, 18)
            page.label("\(battery.percent)" + (strings.language == .french ? " %" : "%"), x + 23, 43, 44, size: 12, color: .secondaryLabelColor)
            status.toolTip = strings.batteryValue(battery)
        }
        let test = page.button(strings[isTesting ? .endTest : .testInput], page.width - 144, 33, 92, symbol: "keyboard") { [weak self] _ in
            guard let self else { return }
            self.setTesting(!self.isTesting)
            self.showHome(keepTesting: true)
        }
        test.identifier = .init("testInput")
        test.isEnabled = isTesting || (available && !permissions.contains(where: \.needsAttention))
        test.isHidden = !test.isEnabled
        if isTesting { test.bezelColor = .controlAccentColor }
        let gear = page.button("", page.width - 48, 33, 32, symbol: "gearshape") { [weak self] _ in self?.showSettings() }
        gear.identifier = .init("settings")
        gear.isBordered = false
        gear.toolTip = strings[.panelSettings]
        gear.setAccessibilityLabel(gear.toolTip)
        page.y = 64
        let missing = permissions.filter(\.needsAttention)
        if !missing.isEmpty {
            page.y += 6
            let y = page.y
            let detail = strings.permissionMissing(missing.map { $0.permission.displayName(in: strings.language) })
            let field = page.message(detail.trimmingCharacters(in: CharacterSet(charactersIn: "○ ")), inset: 44, reserve: 164)
            page.y = max(y + 28, page.y)
            let center = (y + page.y) / 2
            field.frame.origin.y = round(center - field.frame.height / 2)
            page.add(symbol("exclamationmark.triangle.fill"), 18, center - 9, 20, 18).contentTintColor = .systemOrange
            page.button(strings[.permissionCheckAndGrant], page.width - 190, center, 174) { [weak self] _ in
                self?.startPermissionFlow()
            }
            page.y += 8
        } else if isTesting {
            page.y += 10
            let field = page.message(strings[.testInstructions], color: .controlAccentColor, inset: 20)
            if let trialMessage { field.stringValue = trialMessage }
            field.frame.size.height = max(36, field.frame.height)
            page.y = field.frame.maxY
            trialLabel = field
            page.y += 6
        }
        mappings(page)
        audioControls(page)
        present(page, screen: .home)
    }

    func assign(_ action: ActionConfig?, to slot: MappingSlot) {
        if slot.long { config.setLongPressAction(action, for: slot.control) }
        else if let action { config.setAction(action, for: slot.control) }
        onConfigurationChanged?(config)
        showHome()
    }

    func setTesting(_ enabled: Bool) {
        guard enabled != isTesting else { return }
        trialDispatcher.cancelAll()
        trialMessage = nil
        isTesting = enabled
        onTestChanged?()
    }

    private func clearPending() {
        timeout?.invalidate()
        timeout = nil
        writeGeneration &+= 1
        pending = nil
        awaitingReadback = false
    }

    func submit(_ setting: DeviceSetting) {
        guard canSubmit, let onSubmit else { refreshPage(); return }
        failure = nil
        pending = setting
        let generation = writeGeneration
        refreshPage()
        onSubmit(setting) { [weak self] sent in
            guard let self, self.writeGeneration == generation, self.pending == setting else { return }
            if !sent {
                self.clearPending()
                self.failure = .writeError
            } else if setting.confirmed(by: self.currentSnapshot) {
                self.complete(setting)
            } else {
                self.awaitingReadback = true
                self.timeout = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
                    guard let self else { return }
                    self.clearPending()
                    self.failure = .unconfirmed
                    self.refreshPage()
                }
            }
            self.refreshPage()
        }
    }

    private func complete(_ setting: DeviceSetting) {
        clearPending()
        setting.apply(to: &config)
        if setting != .reboot { onConfigurationChanged?(config) }
    }

    func deviceFeedback(_ page: PanelCanvas) {
        if let key = pending != nil ? L10nKey.reading : failure {
            page.y += 10
            page.message(strings[key], color: failure == nil ? .secondaryLabelColor : .systemRed, inset: 20)
        }
    }

    func setConnectionMode(_ enabled: Bool) {
        config.longConnectedMode = enabled
        VibeKeyHIDManager.shared.setLongConnectedMode(enabled)
        onConfigurationChanged?(config)
        refreshPage()
    }

    func refreshDevice() {
        failure = nil
        onRefreshRequested?()
        refreshPage()
    }

    func resetMappings() {
        config = config.resettingKeyMappingsToDefaults()
        onConfigurationChanged?(config)
        showHome()
    }

    func permissionAction(_ permission: VibeKeyPermission) {
        permissionFlowStage = nil
        if permissionCenter.statusProvider(permission) == .granted {
            permissionCenter.openSettings(for: permission)
        } else {
            _ = permissionCenter.requestAndOpenSettings(permission)
        }
        applyPermissionReports(permissionCenter.check())
        schedulePermissionRefresh()
    }

    var permissionReports: [VibeKeyPermissionReport] { permissions }

    private func applyPermissionReports(_ reports: [VibeKeyPermissionReport]) {
        if permissions != reports {
            permissions = reports
            if reports.contains(where: \.needsAttention) { setTesting(false) }
            refreshPage()
        }
        onPermissionsUpdated?(reports)
    }

    func startPermissionFlow() {
        let reports = permissionCenter.check()
        guard let firstMissing = reports.first(where: \.needsAttention)?.permission else {
            permissionFlowStage = nil
            applyPermissionReports(reports)
            return
        }

        permissionFlowStage = firstMissing
        _ = permissionCenter.requestAndOpenSettings(firstMissing)
        applyPermissionReports(permissionCenter.check())
        schedulePermissionRefresh()
    }

    func refreshPermissions() {
        advancePermissionFlowIfNeeded()
        applyPermissionReports(permissionCenter.check())
        if permissionFlowStage != nil {
            schedulePermissionRefresh()
        }
    }

    private func schedulePermissionRefresh() {
        permissionRefreshTimers.forEach { $0.invalidate() }
        permissionRefreshTimers.removeAll()

        // TCC does not provide a callback; brief polling picks up approval
        // without keeping the popover closed or restarting the app.
        for delay in [0.5, 1.5, 3.0, 6.0, 12.0, 24.0, 48.0] {
            permissionRefreshTimers.append(Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
                guard let self else { return }
                self.advancePermissionFlowIfNeeded()
                let reports = self.permissionCenter.check()
                self.applyPermissionReports(reports)
                if self.permissionFlowStage != nil {
                    self.schedulePermissionRefresh()
                }
            })
        }
    }

    private func advancePermissionFlowIfNeeded() {
        guard let stage = permissionFlowStage else { return }
        guard permissionCenter.statusProvider(stage) == .granted else { return }

        let nextMissing = VibeKeyPermission.allCases.first { permission in
            permission != stage && permissionCenter.statusProvider(permission) != .granted
        }

        if let nextMissing {
            permissionFlowStage = nextMissing
            _ = permissionCenter.requestAndOpenSettings(nextMissing)
        } else {
            permissionFlowStage = nil
        }
    }
}
