import AppKit
import VibeKeyCore

@MainActor
public final class VibeKeyPopoverViewController: NSViewController {
    public enum Tab: Int, CaseIterable, Sendable {
        case controls = 0
        case device = 1
        case settings = 2
    }

    public static let defaultWidth: CGFloat = 508
    public static let minPopoverHeight: CGFloat = 420
    public static let maxPopoverHeight: CGFloat = 680
    private static let headerHeight: CGFloat = 56

    private static let testKeys: [UInt16: InputControl] = [
        18: .topButton, 19: .middleButton, 20: .bottomButton,
        49: .knobPress, 123: .knobLeft, 124: .knobRight
    ]

    // MARK: - Callbacks

    public var onConfigurationChanged: ((VibeKeyConfiguration) -> Void)?
    public var onRefreshRequested: (() -> Void)?
    public var onCheckUpdatesRequested: (() -> Void)?
    public var onQuitRequested: (() -> Void)?
    public var onPermissionsUpdated: (([VibeKeyPermissionReport]) -> Void)?
    public var onTestChanged: (() -> Void)?
    public var onSubmit: ((DeviceSetting, @escaping (Bool) -> Void) -> Void)?
    public var onLanguageChanged: ((VibeKeyLanguage?) -> Void)?
    public var onConnectionModeChanged: ((Bool) -> Void)?
    public var onPreferredSizeChanged: ((NSSize) -> Void)?

    // MARK: - State

    public private(set) var strings: VibeKeyStrings
    public private(set) var languagePreference: VibeKeyLanguage?
    public private(set) var config: VibeKeyConfiguration
    public private(set) var currentSnapshot: VibeKeyDeviceInfoSnapshot
    public private(set) var isPowerSaving: Bool
    public private(set) var activeTab: Tab = .controls
    public private(set) var selectedControl: InputControl = .topButton
    public private(set) var isTesting: Bool = false
    public private(set) var permissionReports: [VibeKeyPermissionReport]

    private var customWidth: CGFloat?
    private var lastBodyContentHeight: CGFloat = 0
    private var editorMode: InlineEditorMode?
    private var editorDraft: String = ""
    private var editorValidationError: String?
    private var showPressHelp: Bool = false
    private var hardwareConfirmAction: HardwareConfirmAction?
    private var isConfirmingResetKeys: Bool = false
    private var showKeysResetNotice: Bool = false

    private var pendingSetting: DeviceSetting?
    private var awaitingReadback: Bool = false
    private var writeTimeout: Timer?
    private var writeGeneration: Int = 0
    private var writeFailure: L10nKey?

    private let permissionCenter: VibeKeyPermissionCenter
    private var permissionRefreshTimers: [Timer] = []
    private var permissionFlowStage: VibeKeyPermission?
    private var activationObserver: NSObjectProtocol?
    private var keyMonitor: Any?

    // Live hardware feedback state
    private var pressedControls: Set<InputControl> = []
    private var activeFlashControl: InputControl?
    private var knobTurnOffset: CGFloat = 0
    private var lastReadoutText: String?
    private var lastReadoutIsLive: Bool = false
    private var flashResetTimer: Timer?
    private lazy var trialDispatcher = VibeKeyInputDispatcher { [weak self] trigger in
        self?.handleDisplayedTrigger(trigger, isTest: true)
    }

    // MARK: - Views

    private let rootContainer = RootCanvasView()
    private let headerBar = HeaderBarView()
    private let headerDivider = HairlineDivider()
    private let scrollView = NSScrollView()
    private let bodyDocument = FlippedView()

    private let deckView = HardwareDeckView()
    private let inspectorView = ControlInspectorView()
    private let deviceTabView = DeviceSettingsTabView()
    private let settingsTabView = AppSettingsTabView()

    private var activeWidth: CGFloat {
        customWidth ?? Self.defaultWidth
    }

    public var isDeviceAvailable: Bool {
        currentSnapshot.isConnected
            && !currentSnapshot.receiverOnly
            && currentSnapshot.isDeviceOn != false
            && !isPowerSaving
    }

    public var canSubmit: Bool {
        isDeviceAvailable && pendingSetting == nil
    }

    public var deviceState: L10nKey {
        if !currentSnapshot.isConnected { return .stateNotConnected }
        if currentSnapshot.isDeviceOn == false { return .stateDeviceOff }
        if currentSnapshot.receiverOnly { return .receiverOnly }
        if isPowerSaving { return .statePowerSaving }
        return currentSnapshot.isStandby ? .stateHardwareStandby : .stateConnected
    }

    private var canEnterTesting: Bool {
        isDeviceAvailable && !permissionReports.contains(where: \.needsAttention)
    }

    // MARK: - Init

    public init(
        config: VibeKeyConfiguration,
        snapshot: VibeKeyDeviceInfoSnapshot,
        isPowerSaving: Bool = false,
        strings: VibeKeyStrings = .current,
        languagePreference: VibeKeyLanguage? = nil,
        permissionCenter: VibeKeyPermissionCenter = VibeKeyPermissionCenter(
            statusProvider: VibeKeyPermissionCenter.live.statusProvider,
            requestHandler: VibeKeyPermissionCenter.live.requestHandler,
            settingsOpener: { NSWorkspace.shared.open($0) }
        ),
        observeApplicationActivation: Bool = true
    ) {
        self.config = config
        self.currentSnapshot = snapshot
        self.isPowerSaving = isPowerSaving
        self.strings = strings
        self.languagePreference = languagePreference
        self.permissionCenter = permissionCenter
        self.permissionReports = permissionCenter.check()
        super.init(nibName: nil, bundle: nil)
        preferredContentSize = NSSize(width: Self.defaultWidth, height: 500)

        if observeApplicationActivation {
            activationObserver = NotificationCenter.default.addObserver(
                forName: NSApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refreshPermissions()
                }
            }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        if let activationObserver { NotificationCenter.default.removeObserver(activationObserver) }
        permissionRefreshTimers.forEach { $0.invalidate() }
        writeTimeout?.invalidate()
        flashResetTimer?.invalidate()
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
    }

    // MARK: - Lifecycle

    override public func loadView() {
        rootContainer.frame = NSRect(origin: .zero, size: preferredContentSize)

        headerBar.onSelectTab = { [weak self] tab in
            self?.selectTab(tab)
        }
        rootContainer.addSubview(headerBar)
        rootContainer.addSubview(headerDivider)

        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.scrollerStyle = .overlay
        scrollView.autohidesScrollers = true
        scrollView.horizontalScrollElasticity = .none
        scrollView.documentView = bodyDocument
        rootContainer.addSubview(scrollView)

        wireSubcomponents()
        view = rootContainer
        renderAll(preserveScroll: false)
    }

    override public func viewWillAppear() {
        super.viewWillAppear()
        refreshPermissions()
        installKeyMonitor()
    }

    override public func viewDidLayout() {
        super.viewDidLayout()
        layoutViewport(preserveScroll: true, priorOffset: scrollView.contentView.bounds.minY, forceScrollUpdate: false)
    }

    override public func viewWillDisappear() {
        removeKeyMonitor()
        setTesting(false)
        closeTransientOverlays()
        activeTab = .controls
        super.viewWillDisappear()
    }

    private func wireSubcomponents() {
        deckView.onSelectControl = { [weak self] control in
            self?.selectControl(control)
        }
        deckView.onSimulatePress = { [weak self] control, phase in
            self?.tryPress(control, phase)
        }
        deckView.onToggleTesting = { [weak self] in
            guard let self else { return }
            self.setTesting(!self.isTesting)
            self.renderAll(preserveScroll: true)
        }

        inspectorView.onAssignAction = { [weak self] action, slot in
            self?.assign(action, to: slot)
        }
        inspectorView.onOpenEditor = { [weak self] mode in
            self?.openInlineEditor(mode)
        }
        inspectorView.onCloseEditor = { [weak self] in
            self?.closeInlineEditor()
        }
        inspectorView.onTogglePressHelp = { [weak self] in
            guard let self else { return }
            self.showPressHelp.toggle()
            self.renderAll(preserveScroll: true)
        }
        inspectorView.onDraftTextChanged = { [weak self] text in
            self?.editorDraft = text
            self?.editorValidationError = nil
        }

        deviceTabView.onRefresh = { [weak self] in
            self?.refreshDevice()
        }
        deviceTabView.onSubmitSetting = { [weak self] setting in
            self?.submit(setting)
        }
        deviceTabView.onToggleConnectionMode = { [weak self] enabled in
            self?.setConnectionMode(enabled)
        }
        deviceTabView.onRequestConfirm = { [weak self] action in
            guard let self else { return }
            self.hardwareConfirmAction = action
            self.renderAll(preserveScroll: true)
        }
        deviceTabView.onExecuteConfirm = { [weak self] action in
            guard let self else { return }
            self.hardwareConfirmAction = nil
            self.submit(action == .factoryReset ? .reset : .reboot)
        }

        settingsTabView.onPermissionAction = { [weak self] permission in
            self?.permissionAction(permission)
        }
        settingsTabView.onSelectLanguage = { [weak self] preference in
            self?.selectLanguage(preference)
        }
        settingsTabView.onRequestResetKeysConfirm = { [weak self] confirm in
            guard let self else { return }
            self.isConfirmingResetKeys = confirm
            self.showKeysResetNotice = false
            self.renderAll(preserveScroll: true)
        }
        settingsTabView.onExecuteResetKeys = { [weak self] in
            self?.resetMappings()
        }
        settingsTabView.onCheckUpdates = { [weak self] in
            self?.onCheckUpdatesRequested?()
        }
        settingsTabView.onQuit = { [weak self] in
            self?.onQuitRequested?()
        }
    }

    // MARK: - Public Controls & State Updates

    public func setLayoutWidth(_ width: CGFloat?) {
        customWidth = width
        if isViewLoaded {
            renderAll(preserveScroll: true)
        } else {
            preferredContentSize.width = activeWidth
        }
    }

    public func showHome(keepTesting: Bool = false) {
        if !keepTesting { setTesting(false) }
        closeTransientOverlays()
        activeTab = .controls
        if isViewLoaded {
            renderAll(preserveScroll: false)
        }
    }

    public func selectTab(_ tab: Tab) {
        guard tab != activeTab else { return }
        if tab != .controls {
            resetPressFeedback()
            editorMode = nil
            showPressHelp = false
        }
        if tab != .device {
            hardwareConfirmAction = nil
        }
        if tab != .settings {
            isConfirmingResetKeys = false
            showKeysResetNotice = false
        }
        activeTab = tab
        if isViewLoaded {
            renderAll(preserveScroll: false)
        }
    }

    public func selectControl(_ control: InputControl) {
        let changed = selectedControl != control
        selectedControl = control
        if changed {
            editorMode = nil
            editorDraft = ""
            editorValidationError = nil
            if !control.supportsLongPress {
                showPressHelp = false
            }
        }
        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    public func openInlineEditor(for slot: MappingSlot, command: Bool) {
        openInlineEditor(command ? .shellCommand(slot) : .shortcut(slot))
    }

    private func openInlineEditor(_ mode: InlineEditorMode) {
        selectedControl = mode.slot.control
        editorMode = mode
        editorValidationError = nil
        let existing = mode.slot.action(in: config)
        if let existing, DS.isCustomAction(existing) {
            if case let .shellCommand(cmd) = existing, mode.isCommand {
                editorDraft = cmd
            } else if !mode.isCommand, !DS.isShellCommand(existing) {
                editorDraft = ActionConfigTextCodec.encode(existing)
            } else {
                editorDraft = ""
            }
        } else {
            editorDraft = ""
        }
        renderAll(preserveScroll: true)
        focusInlineEditor()
    }

    public func closeInlineEditor() {
        inspectorView.activeRecorderField?.stopRecordingSilently()
        guard editorMode != nil else { return }
        editorMode = nil
        editorDraft = ""
        editorValidationError = nil
        view.window?.makeFirstResponder(nil)
        renderAll(preserveScroll: true)
    }

    public func setPressHelpVisible(_ visible: Bool) {
        showPressHelp = visible
        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    public func setHardwareConfirm(_ action: HardwareConfirmAction?) {
        hardwareConfirmAction = action
        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    public func setResetKeysConfirm(_ confirming: Bool) {
        isConfirmingResetKeys = confirming
        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    public func setWriteFeedbackForPreview(pending: DeviceSetting?, failure: L10nKey?) {
        self.pendingSetting = pending
        self.writeFailure = failure
        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    public func updateState(
        config: VibeKeyConfiguration,
        snapshot: VibeKeyDeviceInfoSnapshot,
        isPowerSaving: Bool? = nil
    ) {
        let nextPowerSaving = isPowerSaving ?? self.isPowerSaving
        guard self.config != config || currentSnapshot != snapshot || self.isPowerSaving != nextPowerSaving else {
            return
        }
        let configurationChanged = self.config != config
        self.config = config
        self.currentSnapshot = snapshot
        self.isPowerSaving = nextPowerSaving

        if configurationChanged || !isDeviceAvailable {
            resetPressFeedback()
        }
        if !isDeviceAvailable {
            clearPending()
            writeFailure = nil
            hardwareConfirmAction = nil
        } else if let pendingSetting, awaitingReadback, pendingSetting.confirmed(by: snapshot) {
            completePending(pendingSetting)
        }

        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    public func selectLanguage(_ preference: VibeKeyLanguage?) {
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

    public func applyLanguage(_ newStrings: VibeKeyStrings, preference: VibeKeyLanguage?) {
        let changed = strings != newStrings || languagePreference != preference
        strings = newStrings
        languagePreference = preference
        guard changed, isViewLoaded else { return }
        renderAll(preserveScroll: true)
    }

    // MARK: - Live Press Feedback & Safe Dry-Run Testing

    public func setTesting(_ enabled: Bool) {
        let target = enabled && canEnterTesting
        guard target != isTesting else { return }
        resetPressFeedback()
        isTesting = target
        onTestChanged?()
    }

    // Losing a key-up must cancel a pending press without re-enabling system actions.
    private func resetPressFeedback() {
        trialDispatcher.cancelAll()
        pressedControls.removeAll()
        activeFlashControl = nil
        knobTurnOffset = 0
        lastReadoutText = nil
        lastReadoutIsLive = false
        flashResetTimer?.invalidate()
        flashResetTimer = nil
    }

    public func tryPress(_ control: InputControl, _ phase: ButtonPhase) {
        guard isTesting, activeTab == .controls, canEnterTesting else { return }
        updatePhysicalPressVisual(control: control, phase: phase)
        trialDispatcher.handle(control: control, phase: phase, configuration: config)
    }

    public func observePhysicalPress(_ control: InputControl, _ phase: ButtonPhase) {
        guard isViewLoaded else { return }
        updatePhysicalPressVisual(control: control, phase: phase)
    }

    public func observePhysicalTrigger(_ trigger: VibeKeyInputTrigger) {
        guard isViewLoaded else { return }
        handleDisplayedTrigger(trigger, isTest: false)
    }

    private func updatePhysicalPressVisual(control: InputControl, phase: ButtonPhase) {
        switch phase {
        case .down:
            if control == .knobLeft {
                knobTurnOffset = -0.38
                activeFlashControl = control
                scheduleFlashClear()
            } else if control == .knobRight {
                knobTurnOffset = 0.38
                activeFlashControl = control
                scheduleFlashClear()
            } else {
                pressedControls.insert(control)
                activeFlashControl = control
            }
        case .up:
            pressedControls.remove(control)
            if pressedControls.isEmpty {
                scheduleFlashClear()
            }
        }
        deckView.setPressFeedback(
            pressed: pressedControls,
            flashControl: activeFlashControl,
            knobTurnOffset: knobTurnOffset,
            readout: lastReadoutText,
            isLive: lastReadoutIsLive
        )
    }

    private func handleDisplayedTrigger(_ trigger: VibeKeyInputTrigger, isTest: Bool) {
        let slot: MappingSlot
        let result: String
        switch trigger {
        case let .shortPress(control, action):
            slot = MappingSlot(control: control, long: false)
            result = DS.actionName(action, long: false, strings: strings)
        case let .longPressTap(control, action), let .longPressHoldBegin(control, action):
            slot = MappingSlot(control: control, long: true)
            result = DS.actionName(action, long: true, strings: strings)
        case let .longPressHoldEnd(control, action):
            slot = MappingSlot(control: control, long: true)
            result = strings[.testRelease] + " · " + DS.actionName(action, long: false, strings: strings)
        }

        let shortControl: String
        switch slot.control {
        case .topButton, .middleButton, .bottomButton:
            shortControl = slot.control.displayLabel
        case .knobPress:
            shortControl = strings[.pressKnob]
        case .knobLeft:
            shortControl = strings[.turnLeft]
        case .knobRight:
            shortControl = strings[.turnRight]
        }
        let slotCompact = slot.control.supportsLongPress
            ? shortControl + " · " + strings[slot.long ? .mappingHeaderLongPress : .mappingHeaderShortPress]
            : shortControl
        let prefix = isTest ? strings[.testSafeBadge] + " · " : ""
        lastReadoutText = prefix + slotCompact + " → " + result
        lastReadoutIsLive = true
        activeFlashControl = slot.control

        if slot.control == .knobLeft {
            knobTurnOffset = -0.38
        } else if slot.control == .knobRight {
            knobTurnOffset = 0.38
        }

        // Only auto-select the triggered control when no inline editor is actively open,
        // so typing/recording is never disrupted.
        if editorMode == nil, selectedControl != slot.control {
            selectedControl = slot.control
            if isViewLoaded, activeTab == .controls {
                renderAll(preserveScroll: true)
            }
        }

        deckView.setPressFeedback(
            pressed: pressedControls,
            flashControl: activeFlashControl,
            knobTurnOffset: knobTurnOffset,
            readout: lastReadoutText,
            isLive: lastReadoutIsLive
        )
        scheduleFlashClear()
    }

    private func scheduleFlashClear() {
        flashResetTimer?.invalidate()
        flashResetTimer = Timer.scheduledTimer(withTimeInterval: 1.4, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.activeFlashControl = nil
                self.knobTurnOffset = 0
                if !self.isTesting {
                    self.lastReadoutIsLive = false
                }
                self.deckView.setPressFeedback(
                    pressed: self.pressedControls,
                    flashControl: self.activeFlashControl,
                    knobTurnOffset: self.knobTurnOffset,
                    readout: self.lastReadoutText,
                    isLive: self.lastReadoutIsLive
                )
            }
        }
    }

    // MARK: - Actions & Settings Submission

    public func assign(_ action: ActionConfig?, to slot: MappingSlot) {
        if slot.long {
            config.setLongPressAction(action, for: slot.control)
        } else if let action {
            config.setAction(action, for: slot.control)
        }
        editorMode = nil
        editorDraft = ""
        editorValidationError = nil
        showKeysResetNotice = false
        onConfigurationChanged?(config)
        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    public func resetMappings() {
        config = config.resettingKeyMappingsToDefaults()
        isConfirmingResetKeys = false
        showKeysResetNotice = true
        editorMode = nil
        onConfigurationChanged?(config)
        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    public func submit(_ setting: DeviceSetting) {
        guard canSubmit, let onSubmit else {
            if isViewLoaded { renderAll(preserveScroll: true) }
            return
        }
        writeFailure = nil
        pendingSetting = setting
        let generation = writeGeneration
        if isViewLoaded { renderAll(preserveScroll: true) }

        onSubmit(setting) { [weak self] sent in
            Task { @MainActor [weak self] in
                guard let self, self.writeGeneration == generation, self.pendingSetting == setting else { return }
                if !sent {
                    self.clearPending()
                    self.writeFailure = .writeError
                } else if setting.confirmed(by: self.currentSnapshot) {
                    self.completePending(setting)
                } else {
                    self.awaitingReadback = true
                    self.writeTimeout = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
                        Task { @MainActor [weak self] in
                            guard let self else { return }
                            self.clearPending()
                            self.writeFailure = .unconfirmed
                            self.renderAll(preserveScroll: true)
                        }
                    }
                }
                self.renderAll(preserveScroll: true)
            }
        }
    }

    private func completePending(_ setting: DeviceSetting) {
        clearPending()
        setting.apply(to: &config)
        if setting != .reboot {
            onConfigurationChanged?(config)
        }
    }

    private func clearPending() {
        writeTimeout?.invalidate()
        writeTimeout = nil
        writeGeneration &+= 1
        pendingSetting = nil
        awaitingReadback = false
    }

    public func setConnectionMode(_ enabled: Bool) {
        config.longConnectedMode = enabled
        onConnectionModeChanged?(enabled)
        onConfigurationChanged?(config)
        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    public func refreshDevice() {
        writeFailure = nil
        onRefreshRequested?()
        if isViewLoaded {
            renderAll(preserveScroll: true)
        }
    }

    // MARK: - Permissions

    public func permissionAction(_ permission: VibeKeyPermission) {
        permissionFlowStage = nil
        if permissionCenter.statusProvider(permission) == .granted {
            permissionCenter.openSettings(for: permission)
        } else {
            _ = permissionCenter.requestAndOpenSettings(permission)
        }
        applyPermissionReports(permissionCenter.check())
        schedulePermissionRefresh()
    }

    public func startPermissionFlow() {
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

    public func refreshPermissions() {
        advancePermissionFlowIfNeeded()
        applyPermissionReports(permissionCenter.check())
        if permissionFlowStage != nil {
            schedulePermissionRefresh()
        }
    }

    private func applyPermissionReports(_ reports: [VibeKeyPermissionReport]) {
        if permissionReports != reports {
            permissionReports = reports
            if reports.contains(where: \.needsAttention) {
                resetPressFeedback()
            }
            if isViewLoaded {
                renderAll(preserveScroll: true)
            }
        }
        onPermissionsUpdated?(reports)
    }

    private func schedulePermissionRefresh() {
        permissionRefreshTimers.forEach { $0.invalidate() }
        permissionRefreshTimers.removeAll()

        for delay in [0.5, 1.5, 3.0, 6.0, 12.0, 24.0, 48.0] {
            permissionRefreshTimers.append(Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.advancePermissionFlowIfNeeded()
                    let reports = self.permissionCenter.check()
                    self.applyPermissionReports(reports)
                    if self.permissionFlowStage != nil {
                        self.schedulePermissionRefresh()
                    }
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

    // MARK: - Keyboard Loop & Escape Handling

    /// Processes Escape through layered inner loops before allowing popover dismissal.
    /// Returns `true` if handled internally (popover stays open), `false` if popover may close.
    @discardableResult
    public func handleEscapeKey() -> Bool {
        if let recorder = inspectorView.activeRecorderField, recorder.isRecording {
            recorder.cancelRecording()
            return true
        }
        if editorMode != nil {
            closeInlineEditor()
            return true
        }
        if showPressHelp {
            showPressHelp = false
            renderAll(preserveScroll: true)
            return true
        }
        if hardwareConfirmAction != nil {
            hardwareConfirmAction = nil
            renderAll(preserveScroll: true)
            return true
        }
        if isConfirmingResetKeys {
            isConfirmingResetKeys = false
            renderAll(preserveScroll: true)
            return true
        }
        if activeTab != .controls {
            selectTab(.controls)
            return true
        }
        if isTesting {
            setTesting(false)
            renderAll(preserveScroll: true)
            return true
        }
        return false
    }

    private func closeTransientOverlays() {
        inspectorView.activeRecorderField?.stopRecordingSilently()
        editorMode = nil
        editorDraft = ""
        editorValidationError = nil
        showPressHelp = false
        hardwareConfirmAction = nil
        isConfirmingResetKeys = false
        showKeysResetNotice = false
    }

    private func focusInlineEditor() {
        guard let mode = editorMode, let window = view.window else { return }
        if mode.isCommand {
            if let field = inspectorView.activeTextField {
                window.makeFirstResponder(field)
            }
        } else if let recorder = inspectorView.activeRecorderField {
            window.makeFirstResponder(recorder)
            recorder.beginRecording()
        }
    }

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] event in
            guard let self, let window = self.view.window, event.window === window else { return event }

            // Active shortcut recording takes absolute priority over tab hotkeys,
            // modified Escape, and AppKit Tab focus navigation (keyCode 48).
            if let recorder = window.firstResponder as? ShortcutRecorderField, recorder.isRecording {
                if event.type == .flagsChanged {
                    if !recorder.isHardwareTapActive {
                        recorder.flagsChanged(with: event)
                    }
                    return event
                }
                if event.type == .keyDown {
                    if !event.isARepeat {
                        recorder.keyDown(with: event)
                    }
                    return nil
                }
                return event
            }

            // Tab switching with Cmd+1/2/3
            if event.type == .keyDown,
               event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command {
                switch event.keyCode {
                case 18: self.selectTab(.controls); return nil
                case 19: self.selectTab(.device); return nil
                case 20: self.selectTab(.settings); return nil
                default: break
                }
            }

            if event.type == .keyDown,
               event.keyCode == 53,
               event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty {
                return self.handleEscapeKey() ? nil : event
            }

            // Guard test hotkeys so typing in text fields never triggers virtual presses
            let isTypingInField = (window.firstResponder is NSText) || (window.firstResponder is ShortcutRecorderField)
            guard self.isTesting, self.activeTab == .controls, self.canEnterTesting,
                  !isTypingInField,
                  event.modifierFlags.intersection([.command, .control, .option]).isEmpty,
                  let key = Self.testKeys[event.keyCode] else {
                return event
            }
            if !event.isARepeat {
                self.tryPress(key, event.type == .keyDown ? .down : .up)
            }
            return nil
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    // MARK: - Rendering & Layout

    private func renderAll(preserveScroll: Bool) {
        let width = activeWidth
        let priorOffset = preserveScroll ? scrollView.contentView.bounds.minY : 0

        let headerH = Self.headerHeight
        headerBar.configure(
            snapshot: currentSnapshot,
            isPowerSaving: isPowerSaving,
            isAvailable: isDeviceAvailable,
            deviceState: deviceState,
            isTesting: isTesting,
            activeTab: activeTab,
            hasMissingPermissions: permissionReports.contains(where: \.needsAttention),
            strings: strings
        )

        // Detaching the inspector resigns first responder and stops shortcut capture.
        for child in bodyDocument.subviews where activeTab != .controls || child !== inspectorView {
            child.removeFromSuperview()
        }

        let horizontalInset: CGFloat = DS.Space.lg
        let contentW = width - horizontalInset * 2
        var y: CGFloat = DS.Space.md

        switch activeTab {
        case .controls:
            y = buildControlsTab(at: y, x: horizontalInset, width: contentW)
        case .device:
            let h = deviceTabView.render(
                width: contentW,
                config: config,
                snapshot: currentSnapshot,
                isPowerSaving: isPowerSaving,
                isAvailable: isDeviceAvailable,
                canSubmit: canSubmit,
                deviceState: deviceState,
                pending: pendingSetting,
                failure: writeFailure,
                confirmAction: hardwareConfirmAction,
                strings: strings
            )
            deviceTabView.frame = NSRect(x: horizontalInset, y: y, width: contentW, height: h)
            bodyDocument.addSubview(deviceTabView)
            y += h
        case .settings:
            let h = settingsTabView.render(
                width: contentW,
                permissions: permissionReports,
                languagePreference: languagePreference,
                isConfirmingResetKeys: isConfirmingResetKeys,
                showKeysResetNotice: showKeysResetNotice,
                strings: strings
            )
            settingsTabView.frame = NSRect(x: horizontalInset, y: y, width: contentW, height: h)
            bodyDocument.addSubview(settingsTabView)
            y += h
        }

        let bodyContentHeight = y + DS.Space.md + 2
        lastBodyContentHeight = bodyContentHeight
        let desiredTotalHeight = headerH + 1 + bodyContentHeight
        let screenHeight = (view.window?.screen ?? NSScreen.main)?.visibleFrame.height ?? 760
        let clampedHeight = min(max(desiredTotalHeight, Self.minPopoverHeight), Self.maxPopoverHeight, screenHeight - 48)

        let nextSize = NSSize(width: width, height: ceil(clampedHeight))
        if preferredContentSize != nextSize {
            preferredContentSize = nextSize
            onPreferredSizeChanged?(nextSize)
        }

        // Only size rootContainer directly when unhosted; a live NSPopover owns its content view frame.
        if rootContainer.superview == nil {
            rootContainer.frame.size = nextSize
        }
        layoutViewport(preserveScroll: preserveScroll, priorOffset: priorOffset, forceScrollUpdate: true)
    }

    private func layoutViewport(preserveScroll: Bool, priorOffset: CGFloat, forceScrollUpdate: Bool) {
        let hostedSize = rootContainer.superview != nil && rootContainer.bounds.width > 0 && rootContainer.bounds.height > 0
            ? rootContainer.bounds.size
            : preferredContentSize
        let viewportW = hostedSize.width > 0 ? hostedSize.width : activeWidth
        let viewportH = hostedSize.height > 0 ? hostedSize.height : preferredContentSize.height
        let headerH = Self.headerHeight

        let nextHeaderFrame = NSRect(x: 0, y: 0, width: viewportW, height: headerH)
        if headerBar.frame != nextHeaderFrame {
            headerBar.frame = nextHeaderFrame
        }
        let nextDividerFrame = NSRect(x: 0, y: headerH, width: viewportW, height: 1)
        if headerDivider.frame != nextDividerFrame {
            headerDivider.frame = nextDividerFrame
        }

        let scrollH = max(100, viewportH - headerH - 1)
        let nextScrollFrame = NSRect(x: 0, y: headerH + 1, width: viewportW, height: scrollH)
        let scrollFrameChanged = scrollView.frame != nextScrollFrame
        if scrollFrameChanged {
            scrollView.frame = nextScrollFrame
        }

        let docH = max(scrollH, lastBodyContentHeight)
        let nextDocFrame = NSRect(x: 0, y: 0, width: viewportW, height: docH)
        let docFrameChanged = bodyDocument.frame != nextDocFrame
        if docFrameChanged {
            bodyDocument.frame = nextDocFrame
        }

        let maxScroll = max(0, docH - scrollH)
        if forceScrollUpdate {
            let clampedScroll = preserveScroll ? max(0, min(priorOffset, maxScroll)) : 0
            scrollView.contentView.scroll(to: NSPoint(x: 0, y: clampedScroll))
            scrollView.reflectScrolledClipView(scrollView.contentView)
        } else if scrollFrameChanged || docFrameChanged {
            let currentY = scrollView.contentView.bounds.minY
            if currentY > maxScroll {
                scrollView.contentView.scroll(to: NSPoint(x: 0, y: maxScroll))
            }
            scrollView.reflectScrolledClipView(scrollView.contentView)
        }
    }

    private func buildControlsTab(at startY: CGFloat, x: CGFloat, width: CGFloat) -> CGFloat {
        var y = startY

        // Optional inline permission recovery banner
        let missing = permissionReports.filter(\.needsAttention)
        if !missing.isEmpty {
            let banner = buildPermissionBanner(width: width, missing: missing)
            banner.frame.origin = NSPoint(x: x, y: y)
            bodyDocument.addSubview(banner)
            y += banner.frame.height + 10
        }

        // 1. Spatial Interactive AU05 Deck
        let disabledReason: String? = !missing.isEmpty
            ? strings.permissionMissing(missing.map { $0.permission.displayName(in: strings.language) })
                .trimmingCharacters(in: CharacterSet(charactersIn: "○ "))
            : (!isDeviceAvailable ? strings[.hardwareUnavailableHint] : nil)

        deckView.configure(
            config: config,
            snapshot: currentSnapshot,
            isAvailable: isDeviceAvailable,
            strings: strings,
            selectedControl: selectedControl,
            isTesting: isTesting,
            canTest: canEnterTesting,
            testDisabledReason: disabledReason
        )
        deckView.setPressFeedback(
            pressed: pressedControls,
            flashControl: activeFlashControl,
            knobTurnOffset: knobTurnOffset,
            readout: lastReadoutText,
            isLive: lastReadoutIsLive
        )
        deckView.frame = NSRect(x: x, y: y, width: width, height: HardwareDeckView.totalHeight)
        bodyDocument.addSubview(deckView)
        y += HardwareDeckView.totalHeight + 10

        // 2. Contextual Inline Inspector
        let inspectorH = inspectorView.render(
            width: width,
            config: config,
            strings: strings,
            selectedControl: selectedControl,
            editorMode: editorMode,
            showPressHelp: showPressHelp,
            draftText: editorDraft,
            validationError: editorValidationError
        )
        inspectorView.frame = NSRect(x: x, y: y, width: width, height: inspectorH)
        if inspectorView.superview == nil {
            bodyDocument.addSubview(inspectorView)
        }
        y += inspectorH + 10

        // 3. Quick Audio Dock / Offline Connection Recovery Card
        let dock = buildAudioOrStatusCard(width: width)
        dock.frame.origin = NSPoint(x: x, y: y)
        bodyDocument.addSubview(dock)
        y += dock.frame.height

        if let feedbackKey = pendingSetting != nil ? L10nKey.reading : writeFailure {
            y += 6
            let isError = pendingSetting == nil && writeFailure != nil
            let lbl = DS.makeWrappingLabel(
                strings[feedbackKey],
                width: width - 8,
                size: 11.5,
                weight: .medium,
                color: isError ? .systemRed : .secondaryLabelColor
            )
            lbl.identifier = NSUserInterfaceItemIdentifier("vk.audio.feedback")
            lbl.frame.origin = NSPoint(x: x + 4, y: y)
            bodyDocument.addSubview(lbl)
            y += lbl.frame.height
        }

        return y
    }

    private func buildPermissionBanner(width: CGFloat, missing: [VibeKeyPermissionReport]) -> NSView {
        let card = SurfaceCardView()
        card.tone = .warning
        card.identifier = NSUserInterfaceItemIdentifier("vk.banner.permissions")

        let grantBtn = PillButton(title: strings[.permissionCheckAndGrant], style: .primary) { [weak self] _ in
            self?.startPermissionFlow()
        }
        grantBtn.identifier = NSUserInterfaceItemIdentifier("vk.banner.permissions.grant")
        let btnW = min(176, max(112, ceil(grantBtn.intrinsicContentSize.width)))

        let detail = strings.permissionMissing(missing.map { $0.permission.displayName(in: strings.language) })
            .trimmingCharacters(in: CharacterSet(charactersIn: "○ "))
        let textW = max(110, width - 40 - btnW - 18)
        let msg = DS.makeWrappingLabel(detail, width: textW, size: 12, weight: .medium, color: .labelColor)

        let cardH = max(44, msg.frame.height + 18)
        let icon = NSImageView(frame: NSRect(x: 12, y: round((cardH - 16) / 2), width: 16, height: 16))
        icon.image = DS.symbolImage("exclamationmark.triangle.fill", pointSize: 13.5, weight: .semibold)
        icon.contentTintColor = .systemOrange
        card.addSubview(icon)

        msg.frame.origin = NSPoint(x: 36, y: round((cardH - msg.frame.height) / 2))
        card.addSubview(msg)

        grantBtn.frame = NSRect(x: width - 10 - btnW, y: round((cardH - 26) / 2), width: btnW, height: 26)
        card.addSubview(grantBtn)

        card.frame = NSRect(x: 0, y: 0, width: width, height: cardH)
        return card
    }

    private func buildAudioOrStatusCard(width: CGFloat) -> NSView {
        let card = SurfaceCardView()

        if !isDeviceAvailable {
            card.identifier = NSUserInterfaceItemIdentifier("vk.card.unavailable")
            let hint: L10nKey
            let glyph: String
            if !currentSnapshot.isConnected {
                hint = .panelPlugIn
                glyph = "cable.connector"
            } else if currentSnapshot.receiverOnly {
                hint = .waitingForDevice
                glyph = "antenna.radiowaves.left.and.right"
            } else if currentSnapshot.isDeviceOn == false {
                hint = .stateDeviceOffReceiverConnected
                glyph = "power"
            } else {
                hint = .wakeDevice
                glyph = "moon.zzz.fill"
            }

            let canRefresh = currentSnapshot.receiverOnly
            let refreshBtn = PillButton(title: strings[.buttonRefresh], symbol: "arrow.clockwise", style: .secondary) { [weak self] _ in
                self?.refreshDevice()
            }
            refreshBtn.identifier = NSUserInterfaceItemIdentifier("vk.audio.refresh")
            let btnW: CGFloat = canRefresh ? min(110, max(78, ceil(refreshBtn.intrinsicContentSize.width))) : 0

            let textW = max(110, width - 42 - (canRefresh ? btnW + 18 : 14))
            let titleText = strings[deviceState]
            let titleLbl = DS.makeLabel(titleText, size: 12.5, weight: .semibold, color: .labelColor)
            let titleH = ceil(titleLbl.intrinsicContentSize.height)

            let bodyLbl = DS.makeWrappingLabel(strings[hint], width: textW, size: 11.5, color: .secondaryLabelColor)

            let cardH = max(54, titleH + bodyLbl.frame.height + 24)
            let icon = NSImageView(frame: NSRect(x: 13, y: round((cardH - 18) / 2), width: 18, height: 18))
            icon.image = DS.symbolImage(glyph, pointSize: 14, weight: .medium)
            icon.contentTintColor = isPowerSaving ? .systemOrange : .secondaryLabelColor
            card.addSubview(icon)

            let textTop = round((cardH - (titleH + 2 + bodyLbl.frame.height)) / 2)
            titleLbl.frame = NSRect(x: 40, y: textTop, width: textW, height: titleH)
            card.addSubview(titleLbl)

            bodyLbl.frame.origin = NSPoint(x: 40, y: titleLbl.frame.maxY + 2)
            card.addSubview(bodyLbl)

            if canRefresh {
                refreshBtn.frame = NSRect(x: width - 12 - btnW, y: round((cardH - 26) / 2), width: btnW, height: 26)
                card.addSubview(refreshBtn)
            }

            card.frame = NSRect(x: 0, y: 0, width: width, height: cardH)
            return card
        }

        // Available: Microphone + 4-level Noise Reduction card
        card.identifier = NSUserInterfaceItemIdentifier("vk.card.audio")
        let mic = currentSnapshot.micEnabled
        let level = currentSnapshot.micNoiseReduction

        let rowH: CGFloat = 40
        var cy: CGFloat = 0

        // Row 1: Microphone
        let micIcon = NSImageView(frame: NSRect(x: 12, y: cy + 12, width: 16, height: 16))
        micIcon.image = DS.symbolImage(mic == false ? "mic.slash.fill" : "mic.fill", pointSize: 12.5, weight: .medium)
        micIcon.contentTintColor = mic == true ? .controlAccentColor : .secondaryLabelColor
        card.addSubview(micIcon)

        let micLbl = DS.makeLabel(strings[.labelMicrophone], size: 12.5, weight: .medium, color: .labelColor)
        let micLblH = ceil(micLbl.intrinsicContentSize.height)
        micLbl.frame = NSRect(x: 36, y: cy + round((rowH - micLblH) / 2), width: width - 140, height: micLblH)
        card.addSubview(micLbl)

        if let mic {
            let sw = NSSwitch()
            sw.identifier = NSUserInterfaceItemIdentifier("vk.audio.mic")
            sw.setAccessibilityLabel(strings[.labelMicrophone])
            sw.state = mic ? .on : .off
            sw.isEnabled = canSubmit
            sw.target = self
            sw.action = #selector(handleToggleMic(_:))
            sw.frame = NSRect(x: width - 52, y: cy + round((rowH - 24) / 2), width: 40, height: 24)
            card.addSubview(sw)
        } else {
            let refreshBtn = PillButton(title: strings[.buttonRefresh], symbol: "arrow.clockwise", style: .ghost) { [weak self] _ in
                self?.refreshDevice()
            }
            refreshBtn.isEnabled = canSubmit
            let rw = min(104, max(72, ceil(refreshBtn.intrinsicContentSize.width)))
            refreshBtn.frame = NSRect(x: width - 12 - rw, y: cy + round((rowH - 24) / 2), width: rw, height: 24)
            card.addSubview(refreshBtn)
        }

        cy += rowH
        card.addSubview(HairlineDivider(frame: NSRect(x: 12, y: cy, width: width - 24, height: 1)))
        cy += 1

        // Row 2: 4-level Noise Reduction
        let nrIcon = NSImageView(frame: NSRect(x: 12, y: cy + 12, width: 16, height: 16))
        nrIcon.image = DS.symbolImage("waveform", pointSize: 12.5, weight: .medium)
        nrIcon.contentTintColor = (mic == true && (level ?? 0) > 0) ? .controlAccentColor : .secondaryLabelColor
        card.addSubview(nrIcon)

        let levels: [L10nKey] = [.noiseOff, .noiseLow, .noiseMid, .noiseHigh]
        let labels = levels.map { strings[$0] }
        let segFont = NSFont.systemFont(ofSize: 12.5, weight: .regular)
        let idealSegWidths = labels.map { max(42, DS.measureSingleLineWidth($0, font: segFont) + 18) }
        let maxSegTotal = min(252, width - 154)
        let idealTotal = idealSegWidths.reduce(0, +) + 8
        let segW = min(maxSegTotal, max(188, idealTotal))
        let usable = segW - 8
        let sumW = max(1, idealSegWidths.reduce(0, +))

        let seg = NSSegmentedControl(
            labels: labels,
            trackingMode: .selectOne,
            target: self,
            action: #selector(handleSelectNoise(_:))
        )
        seg.identifier = NSUserInterfaceItemIdentifier("vk.audio.noise")
        seg.setAccessibilityLabel(strings[.noise])
        seg.segmentStyle = .rounded
        for i in 0..<4 {
            let w = floor(usable * (idealSegWidths[i] / sumW))
            seg.setWidth(w, forSegment: i)
            seg.setSelected(level == UInt8(i), forSegment: i)
        }
        seg.isEnabled = canSubmit && mic == true
        seg.frame = NSRect(x: width - 12 - segW, y: cy + round((rowH - 26) / 2), width: segW, height: 26)
        card.addSubview(seg)

        let nrLbl = DS.makeLabel(strings[.noise], size: 12.5, weight: .medium, color: mic == false ? .secondaryLabelColor : .labelColor)
        let nrLblH = ceil(nrLbl.intrinsicContentSize.height)
        nrLbl.frame = NSRect(x: 36, y: cy + round((rowH - nrLblH) / 2), width: seg.frame.minX - 44, height: nrLblH)
        if nrLbl.intrinsicContentSize.width > nrLbl.frame.width { nrLbl.toolTip = strings[.noise] }
        card.addSubview(nrLbl)

        cy += rowH
        card.frame = NSRect(x: 0, y: 0, width: width, height: cy)
        return card
    }

    @objc private func handleToggleMic(_ sender: NSSwitch) {
        submit(.microphone(sender.state == .on))
    }

    @objc private func handleSelectNoise(_ sender: NSSegmentedControl) {
        guard (0...3).contains(sender.selectedSegment) else { return }
        submit(.noiseReduction(UInt8(sender.selectedSegment)))
    }
}

// MARK: - Root Canvas & Persistent Header

private final class RootCanvasView: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        DS.canvas.setFill()
        bounds.fill()
    }
}

private final class HeaderBarView: NSView {
    override var isFlipped: Bool { true }

    var onSelectTab: ((VibeKeyPopoverViewController.Tab) -> Void)?

    private let iconView = AU05AppBadgeView()
    private let titleLabel = DS.makeLabel("VibeKey Elements", size: 13.5, weight: .semibold, color: .labelColor)
    private let statusDot = NSView()
    private let statusLabel = DS.makeLabel("", size: 11.5, weight: .regular, color: .secondaryLabelColor, tabular: true)
    private let batteryIcon = NSImageView()
    private let batteryLabel = DS.makeLabel("", size: 11.5, weight: .medium, color: .secondaryLabelColor, tabular: true)
    private let modeControl = SegmentedModeControl()

    private var statusDotColor: NSColor = .tertiaryLabelColor
    private var showBattery = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        addSubview(iconView)
        addSubview(titleLabel)
        addSubview(statusLabel)
        addSubview(batteryIcon)
        addSubview(batteryLabel)

        modeControl.onSelect = { [weak self] idx in
            if let tab = VibeKeyPopoverViewController.Tab(rawValue: idx) {
                self?.onSelectTab?(tab)
            }
        }
        addSubview(modeControl)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(
        snapshot: VibeKeyDeviceInfoSnapshot,
        isPowerSaving: Bool,
        isAvailable: Bool,
        deviceState: L10nKey,
        isTesting: Bool,
        activeTab: VibeKeyPopoverViewController.Tab,
        hasMissingPermissions: Bool,
        strings: VibeKeyStrings
    ) {
        if isTesting {
            statusDotColor = DS.accentInk
        } else if isAvailable {
            statusDotColor = snapshot.isStandby ? .systemOrange : .systemGreen
        } else if isPowerSaving {
            statusDotColor = .systemOrange
        } else {
            statusDotColor = .tertiaryLabelColor
        }

        statusLabel.stringValue = isTesting ? strings[.testSafeBadge] : strings[deviceState]
        statusLabel.textColor = isTesting ? DS.accentInk : .secondaryLabelColor
        statusLabel.toolTip = strings[.deviceName] + " · " + strings[deviceState]

        if let battery = snapshot.battery, isAvailable {
            showBattery = true
            batteryIcon.isHidden = false
            batteryLabel.isHidden = false
            batteryIcon.image = DS.symbolImage(DS.batterySymbol(for: battery), pointSize: 11.5, weight: .regular)
            batteryIcon.contentTintColor = battery.isCharging ? .systemGreen : .secondaryLabelColor
            batteryLabel.stringValue = DS.formatPercent(battery.percent, language: strings.language)
            batteryLabel.toolTip = strings.batteryValue(battery)
            batteryIcon.toolTip = batteryLabel.toolTip
        } else {
            showBattery = false
            batteryIcon.isHidden = true
            batteryLabel.isHidden = true
        }

        modeControl.segments = [
            .init(id: "vk.tab.controls", title: strings[.tabControls], symbol: "dial.medium", showAttentionDot: false),
            .init(id: "vk.tab.device", title: strings[.tabDevice], symbol: "slider.horizontal.3", showAttentionDot: false),
            .init(id: "vk.tab.settings", title: strings[.tabSettings], symbol: "gearshape", showAttentionDot: hasMissingPermissions && activeTab != .settings)
        ]
        modeControl.selectedIndex = activeTab.rawValue
        needsLayout = true
        needsDisplay = true
    }

    override func layout() {
        super.layout()
        let w = bounds.width
        let h = bounds.height

        iconView.frame = NSRect(x: 16, y: round((h - 30) / 2), width: 30, height: 30)

        let desiredSegW = modeControl.idealWidth(compact: false)
        let maxSegW = min(desiredSegW, w - 224)
        let segW = max(108, maxSegW)
        let segH: CGFloat = 28
        modeControl.frame = NSRect(x: w - 16 - segW, y: round((h - segH) / 2), width: segW, height: segH)

        let leftX: CGFloat = 54
        let availW = max(80, modeControl.frame.minX - leftX - 10)

        let titleH = ceil(titleLabel.intrinsicContentSize.height)
        titleLabel.frame = NSRect(x: leftX, y: 11, width: availW, height: titleH)

        let statusY: CGFloat = 31
        let statusFont = statusLabel.font ?? NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        let batFont = batteryLabel.font ?? NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .medium)
        let statusH = ceil(statusLabel.intrinsicContentSize.height)

        var batReserve: CGFloat = 0
        var batTextW: CGFloat = 0
        if showBattery {
            batTextW = DS.measureSingleLineWidth(batteryLabel.stringValue, font: batFont) + 6
            batReserve = 8 + 16 + 3 + batTextW
        }

        let measuredStatusW = DS.measureSingleLineWidth(statusLabel.stringValue, font: statusFont) + 6
        let statusMaxW = max(44, availW - 11 - batReserve)
        let statusTextW = min(measuredStatusW, statusMaxW)
        statusLabel.frame = NSRect(x: leftX + 11, y: statusY, width: statusTextW, height: statusH)

        if showBattery {
            let bx = statusLabel.frame.maxX + 6
            batteryIcon.frame = NSRect(x: bx, y: statusY + 1, width: 16, height: 13)
            let maxBatW = max(0, modeControl.frame.minX - (bx + 19) - 6)
            batteryLabel.frame = NSRect(x: bx + 19, y: statusY, width: min(batTextW, maxBatW), height: statusH)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        DS.headerBg.setFill()
        bounds.fill()

        // Draw crisp 6px semantic status dot aligned to status baseline
        let dotRect = NSRect(x: 54, y: 35.5, width: 6, height: 6)
        statusDotColor.setFill()
        NSBezierPath(ovalIn: dotRect).fill()
    }
}
