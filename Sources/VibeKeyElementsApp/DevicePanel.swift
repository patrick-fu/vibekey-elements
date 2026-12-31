import AppKit
import VibeKeyCore

extension SettingsViewController {
    func audioControls(_ page: PanelCanvas) {
        page.y += 12
        if !available {
            let hint: L10nKey
            if !currentSnapshot.isConnected { hint = .panelPlugIn }
            else if currentSnapshot.receiverOnly { hint = .waitingForDevice }
            else { hint = currentSnapshot.isDeviceOn == false ? .stateDeviceOffReceiverConnected : .wakeDevice }
            let top = page.y
            let canRefresh = currentSnapshot.receiverOnly
            let text = page.message(strings[hint], color: .secondaryLabelColor, inset: 48, reserve: canRefresh ? 76 : 0)
            page.y = max(page.y, top + 26)
            let center = (top + page.y) / 2
            text.frame.origin.y = round(center - text.frame.height / 2)
            let glyph = deviceState == .statePowerSaving ? "moon.zzz" : currentSnapshot.receiverOnly ? "antenna.radiowaves.left.and.right" : "cable.connector"
            page.add(symbol(glyph), 20, center - 10, 20, 20)
            if canRefresh {
                page.button(strings[.buttonRefresh], page.width - 120, center, 102) { [weak self] _ in self?.refreshDevice() }
            }
            return
        }
        let wide = strings.language != .simplifiedChinese || page.width < 440
        let mic = currentSnapshot.micEnabled
        let level = currentSnapshot.micNoiseReduction
        if mic == nil || level == nil {
            page.section(strings[.audio])
            let button = page.button(strings[.buttonRefresh], page.width - 160, page.y - 15, 144) { [weak self] _ in self?.refreshDevice() }
            button.isBordered = false
            button.contentTintColor = .controlAccentColor
            button.isEnabled = canSubmit
        }
        page.surface(wide ? 84 : 48)
        let center = page.y + (wide ? 21 : 24)
        page.add(symbol(mic == false ? "mic.slash" : "mic"), 28, center - 10, 20, 20)
        page.label(strings[.labelMicrophone], 56, center, wide ? 200 : 68, weight: .medium)
        let sw = page.add(NSSwitch(), wide ? page.width - 75 : 126, center - 12, 40, 24)
        sw.identifier = .init("microphone")
        sw.setAccessibilityLabel(strings[.labelMicrophone])
        sw.target = self
        sw.action = #selector(toggleMic(_:))
        sw.state = mic == true ? .on : .off
        sw.isHidden = mic == nil
        sw.isEnabled = canSubmit
        if mic == nil {
            page.label(strings[.unknown], wide ? page.width - 116 : 124, center, wide ? 84 : 56,
                       color: .secondaryLabelColor).alignment = .right
        }
        let nrY = wide ? page.y + 63 : center
        if wide {
            page.y += 42
            page.divider()
            page.y -= 42
        } else {
            let split = NSBox()
            split.boxType = .separator
            page.add(split, 196, center - 12, 1, 24)
        }
        if wide { page.add(symbol("waveform"), 28, nrY - 10, 20, 20) }
        page.label(strings[.noise], wide ? 56 : 212, nrY, wide ? 154 : 44, weight: .medium)
        let levels: [L10nKey] = [.noiseOff, .noiseLow, .noiseMid, .noiseHigh]
        let seg = NSSegmentedControl(labels: levels.map { strings[$0] }, trackingMode: .selectOne,
                                     target: self, action: #selector(selectNoise(_:)))
        seg.identifier = .init("noise")
        seg.setAccessibilityLabel(strings[.noise])
        seg.segmentStyle = .rounded
        let x: CGFloat = wide ? min(210, page.width - 222) : 268
        let width = page.width - 28 - x
        for i in 0..<4 {
            seg.setWidth(floor((width - 8) / 4), forSegment: i)
            seg.setSelected(level == UInt8(i), forSegment: i)
        }
        seg.isEnabled = canSubmit && mic == true
        page.add(seg, x, nrY - 13, width, 26)
        page.y += wide ? 84 : 48
        deviceFeedback(page)
    }

    @objc private func toggleMic(_ sender: NSSwitch) { submit(.microphone(sender.state == .on)) }
    @objc private func selectNoise(_ sender: NSSegmentedControl) {
        guard (0...3).contains(sender.selectedSegment) else { return }
        submit(.noiseReduction(UInt8(sender.selectedSegment)))
    }

    func showSettings() {
        setTesting(false)
        let page = PanelCanvas(frame: canvasFrame)
        backHeader(page, title: strings[.panelSettings])
        let refresh = page.button(strings[.buttonRefresh], page.width - 138, 32, 120, symbol: "arrow.clockwise") { [weak self] _ in
            self?.refreshDevice()
        }
        refresh.isEnabled = canSubmit || currentSnapshot.receiverOnly
        let snapshot = currentSnapshot
        page.y += 12
        page.deviceIcon(at: page.y - 4)
        let info = VibeKeyDevicePresentation(snapshot: snapshot, isLocalPowerSaving: VibeKeyHIDManager.shared.isPowerSaving, strings: strings)
        let title = strings[.deviceName] + "  ·  " + strings[deviceState]
        let titleRow = page.label(title, 64, page.y + 9, page.width - 84, weight: .semibold)
        titleRow.toolTip = info.panelStatusText
        if available, let battery = snapshot.battery {
            let level = strings.batteryValue(battery)
            let left = 72 + ceil(titleRow.intrinsicContentSize.width)
            let power = page.label(level, left, page.y + 9, page.width - left - 20, size: 12, color: .secondaryLabelColor)
            power.alignment = .right
            power.toolTip = level
        }
        page.y += 22
        let details = deviceState == .statePowerSaving ? strings[.wakeDevice] : info.panelHardwareInfoText
        let field = page.message(details, color: .secondaryLabelColor, inset: 64)
        field.toolTip = info.panelHardwareInfoText
        page.y += 16
        page.surface(160)
        let led = LEDMode.allCases.map { ($0 == .auto ? strings[.ledAutomatic] : $0.displayName(in: strings.language), DeviceSetting.led($0)) }
        let standby = VibeKeyHardwareOptions.standbyOptions.map { (strings[$0.titleKey], DeviceSetting.standby($0.seconds)) }
        let sleep = VibeKeyHardwareOptions.sleepOptions.map { (strings[$0.titleKey], DeviceSetting.sleep($0.seconds)) }
        option(page, label: strings[.hwLED] + " · " + strings[.lastSent], items: led, value: .led(config.ledMode))
        page.divider()
        option(page, label: strings[.hwStandby], items: standby, value: currentSnapshot.standbyTimeSeconds.map(DeviceSetting.standby))
        page.divider()
        option(page, label: strings[.hwSleep], items: sleep, value: currentSnapshot.sleepTimeSeconds.map(DeviceSetting.sleep))
        page.divider()
        page.label(strings[.longConnectMode], 28, page.y + 20, page.width - 110)
        let keep = page.add(NSSwitch(), page.width - 75, page.y + 8, 40, 24)
        keep.state = config.longConnectedMode ? .on : .off
        keep.setAccessibilityLabel(strings[.longConnectMode])
        keep.target = self
        keep.action = #selector(toggleConnection(_:))
        keep.isEnabled = canSubmit || (currentSnapshot.isConnected && VibeKeyHIDManager.shared.isPowerSaving)
        page.y += 40
        deviceFeedback(page)
        page.section(strings[.sectionGeneral])
        page.surface(40)
        languageOption(page)
        page.section(strings[.sectionPermissions])
        page.surface(80)
        for (i, report) in permissionReports.enumerated() {
            if i > 0 { page.divider() }
            let permission = report.permission
            let name = permission.displayName(in: strings.language)
            page.label(name, 28, page.y + 20, page.width - 294)
            let status = report.statusTitle(in: strings.language)
            let button = page.button(report.needsAttention ? strings[.permissionCheckAndGrant] : status,
                                     page.width - 204, page.y + 20, 176,
                                     symbol: report.needsAttention ? nil : "checkmark.circle") { [weak self] _ in
                self?.permissionAction(permission)
            }
            if !report.needsAttention {
                button.isBordered = false
                button.contentTintColor = .secondaryLabelColor
                let width = ceil(button.intrinsicContentSize.width) + 12
                button.frame.origin.x = page.width - 26 - width
                button.frame.size.width = width
            }
            let action = strings[report.needsAttention ? .permissionCheckAndGrant : .permissionOpenSettings]
            button.toolTip = action + " · " + permission.usageDescription(in: strings.language)
            button.setAccessibilityLabel(name + " · " + status + " · " + action)
            page.y += 40
        }
        page.section(strings[.sectionMaintenance])
        page.surface(120)
        for (index, action) in [Maintenance.keys, .hardware, .reboot].enumerated() {
            if index > 0 { page.divider() }
            let button = page.button(strings[action.title] + "…", 28, page.y + 20, page.width - 56, symbol: "chevron.right") { [weak self] _ in
                self?.confirm(action)
            }
            button.isBordered = false
            button.imagePosition = .imageTrailing
            button.contentTintColor = .labelColor
            button.alignment = .left
            button.isEnabled = action == .keys || canSubmit
            page.y += 40
        }
        page.y += 30
        page.button(strings[.buttonCheckUpdates], 16, page.y, 212) { [weak self] _ in self?.onCheckUpdatesRequested?() }
        page.button(strings[.quit], page.width - 118, page.y, 102) { [weak self] _ in self?.onQuitRequested?() }
        page.y += 16
        present(page, screen: .settings)
    }

    @objc private func toggleConnection(_ sender: NSSwitch) {
        setConnectionMode(sender.state == .on)
    }

    private func languageOption(_ page: PanelCanvas) {
        let x = floor(page.width / 2)
        let label = strings[.language]
        page.label(label, 28, page.y + 20, x - 38)
        let selected = languagePreference?.nativeName ?? strings[.languageSystem]
        let button = page.button(selected, x, page.y + 20, page.width - 28 - x, symbol: "chevron.down") { [weak self] button in
            guard let self else { return }
            let menu = NSMenu()
            menu.addItem(PanelMenuItem(self.strings[.languageSystem], selected: self.languagePreference == nil) { [weak self] in
                self?.selectLanguage(nil)
            })
            menu.addItem(NSMenuItem.separator())
            for language in VibeKeyLanguage.allCases {
                menu.addItem(PanelMenuItem(language.nativeName, selected: self.languagePreference == language) { [weak self] in
                    self?.selectLanguage(language)
                })
            }
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY), in: button)
        }
        button.identifier = .init("language")
        button.imagePosition = .imageTrailing
        button.setAccessibilityLabel(label + " · " + selected)
        page.y += 40
    }

    private func option(_ page: PanelCanvas, label: String, items: [(String, DeviceSetting)], value: DeviceSetting?) {
        let x = floor(page.width / 2)
        page.label(label, 28, page.y + 20, x - 38)
        let selected = items.first { $0.1 == value }?.0 ?? strings[.unknown]
        let button = page.button(available ? selected : "—", x, page.y + 20, page.width - 28 - x, symbol: "chevron.down") { [weak self] button in
            let menu = NSMenu()
            for (name, item) in items {
                menu.addItem(PanelMenuItem(name, selected: item == value) { self?.submit(item) })
            }
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY), in: button)
        }
        button.imagePosition = .imageTrailing
        button.setAccessibilityLabel(label + " · " + button.title)
        button.isEnabled = canSubmit
        page.y += 40
    }

    private enum Maintenance {
        case keys, hardware, reboot
        var title: L10nKey {
            switch self {
            case .keys: return .buttonResetKeys
            case .hardware: return .buttonFactoryReset
            case .reboot: return .buttonReboot
            }
        }
        var warning: L10nKey {
            switch self {
            case .keys: return .resetKeyWarning
            case .hardware: return .resetDeviceWarning
            case .reboot: return .rebootWarning
            }
        }
    }

    private func confirm(_ action: Maintenance) {
        let page = PanelCanvas(frame: canvasFrame)
        page.section(strings[action.title])
        page.message(strings[action.warning], inset: 20)
        page.y += 34
        page.button(strings[.cancel], 18, page.y, 110) { [weak self] _ in self?.showSettings() }
        let confirm = page.button(strings[action.title], page.width - 282, page.y, 264) { [weak self] _ in
            guard let self else { return }
            if action == .keys { self.resetMappings() }
            else {
                self.showSettings()
                self.submit(action == .hardware ? .reset : .reboot)
            }
        }
        confirm.hasDestructiveAction = true
        confirm.contentTintColor = .systemRed
        page.y += 18
        present(page, screen: action == .keys ? .confirmation : .hardwareConfirmation)
    }
}
