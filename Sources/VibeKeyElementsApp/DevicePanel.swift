import AppKit
import VibeKeyCore

extension SettingsViewController {
    func audioControls(_ page: PanelCanvas) {
        page.section(strings[.audio])
        let wide = strings.language != .simplifiedChinese
        let mic = available ? currentSnapshot.micEnabled : nil
        let level = available ? currentSnapshot.micNoiseReduction : nil
        if currentSnapshot.receiverOnly || (available && (mic == nil || level == nil)) {
            let button = page.button(strings[.buttonRefresh], page.width - 160, page.y - 17, 144) { [weak self] _ in self?.refreshDevice() }
            button.isBordered = false
            button.contentTintColor = .controlAccentColor
            button.isEnabled = canSubmit || currentSnapshot.receiverOnly
        }
        page.surface(wide ? 88 : 56)
        let center = page.y + (wide ? 23 : 28)
        page.add(symbol(mic == false ? "mic.slash" : "mic"), 28, center - 10, 20, 20)
        page.label(strings[.labelMicrophone], 56, center, wide ? 200 : 68, weight: .medium)
        let sw = page.add(NSSwitch(), wide ? page.width - 68 : 126, center - 12, 40, 24)
        sw.identifier = .init("microphone")
        sw.setAccessibilityLabel(strings[.labelMicrophone])
        sw.target = self
        sw.action = #selector(toggleMic(_:))
        sw.state = mic == true ? .on : .off
        sw.isHidden = mic == nil
        sw.isEnabled = canSubmit
        if mic == nil {
            page.label(available ? strings[.unknown] : "—", wide ? page.width - 116 : 124, center, wide ? 84 : 56,
                       color: .secondaryLabelColor).alignment = .right
        }
        let nrY = wide ? page.y + 64 : center
        if wide {
            page.y += 44
            page.divider()
            page.y -= 44
        } else {
            let split = NSBox()
            split.boxType = .separator
            page.add(split, 196, center - 12, 1, 24)
        }
        page.label(strings[.noise], wide ? 30 : 212, nrY, wide ? 178 : 44, weight: .medium)
        let levels: [L10nKey] = [.noiseOff, .noiseLow, .noiseMid, .noiseHigh]
        let seg = NSSegmentedControl(labels: levels.map { strings[$0] }, trackingMode: .selectOne,
                                     target: self, action: #selector(selectNoise(_:)))
        seg.identifier = .init("noise")
        seg.setAccessibilityLabel(strings[.noise])
        seg.segmentStyle = .rounded
        let x: CGFloat = wide ? 210 : 268
        let width = page.width - 28 - x
        for i in 0..<4 {
            seg.setWidth(floor((width - 8) / 4), forSegment: i)
            seg.setSelected(level == UInt8(i), forSegment: i)
        }
        seg.isEnabled = canSubmit && mic != false
        page.add(seg, x, nrY - 13, width, 26)
        page.y += wide ? 88 : 56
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
        page.button(strings[.buttonRefresh], page.width - 148, 32, 128) { [weak self] _ in
            self?.refreshDevice()
        }.isEnabled = canSubmit || currentSnapshot.receiverOnly
        let presentation = VibeKeyDevicePresentation(snapshot: currentSnapshot, isLocalPowerSaving: VibeKeyHIDManager.shared.isPowerSaving, strings: strings)
        page.y += 8
        page.message(presentation.panelStatusText, inset: 20)
        page.y += 4
        page.message(presentation.panelHardwareInfoText, color: .secondaryLabelColor, inset: 20)
        page.y += 12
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
        let keep = page.add(NSSwitch(), page.width - 68, page.y + 8, 40, 24)
        keep.state = config.longConnectedMode ? .on : .off
        keep.setAccessibilityLabel(strings[.longConnectMode])
        keep.target = self
        keep.action = #selector(toggleConnection(_:))
        keep.isEnabled = canSubmit || (currentSnapshot.isConnected && VibeKeyHIDManager.shared.isPowerSaving)
        page.y += 40
        deviceFeedback(page)
        page.section(strings[.sectionPermissions])
        page.surface(80)
        for (i, report) in permissionReports.enumerated() {
            if i > 0 { page.divider() }
            let permission = report.permission
            let name = permission.displayName(in: strings.language)
            page.label(name, 28, page.y + 20, page.width - 328)
            page.label(report.statusTitle(in: strings.language), page.width - 294, page.y + 20, 92, size: 12,
                       color: report.needsAttention ? .systemOrange : .secondaryLabelColor).alignment = .right
            let button = page.button(strings[report.needsAttention ? .permissionCheckAndGrant : .permissionOpenSettings], page.width - 194, page.y + 20, 166) { [weak self] _ in
                self?.permissionAction(permission)
            }
            button.toolTip = permission.usageDescription(in: strings.language)
            button.setAccessibilityLabel(name + " · " + button.title)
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
            button.contentTintColor = .controlAccentColor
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
