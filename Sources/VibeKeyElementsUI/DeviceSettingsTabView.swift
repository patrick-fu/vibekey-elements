import AppKit
import VibeKeyCore

public enum HardwareConfirmAction: Equatable, Sendable {
    case factoryReset
    case reboot
}

final class DeviceSettingsTabView: NSView {
    override var isFlipped: Bool { true }

    var onRefresh: (() -> Void)?
    var onSubmitSetting: ((DeviceSetting) -> Void)?
    var onToggleConnectionMode: ((Bool) -> Void)?
    var onRequestConfirm: ((HardwareConfirmAction?) -> Void)?
    var onExecuteConfirm: ((HardwareConfirmAction) -> Void)?

    private var keepAliveSwitch: NSSwitch?

    func render(
        width: CGFloat,
        config: VibeKeyConfiguration,
        snapshot: VibeKeyDeviceInfoSnapshot,
        isPowerSaving: Bool,
        isAvailable: Bool,
        canSubmit: Bool,
        deviceState: L10nKey,
        pending: DeviceSetting?,
        failure: L10nKey?,
        confirmAction: HardwareConfirmAction?,
        strings: VibeKeyStrings
    ) -> CGFloat {
        subviews.forEach { $0.removeFromSuperview() }
        keepAliveSwitch = nil

        var y: CGFloat = 0

        // 1. Hardware Telemetry Card
        y = addTelemetryCard(
            y: y,
            width: width,
            snapshot: snapshot,
            isPowerSaving: isPowerSaving,
            isAvailable: isAvailable,
            canSubmit: canSubmit,
            deviceState: deviceState,
            strings: strings
        )
        y += 12

        // 2. Lighting & Power Section
        y = addSectionHeader(strings[.sectionHardware], y: y, width: width)
        y = addHardwareControlsCard(
            y: y,
            width: width,
            config: config,
            snapshot: snapshot,
            isPowerSaving: isPowerSaving,
            isAvailable: isAvailable,
            canSubmit: canSubmit,
            strings: strings
        )

        if let feedbackKey = pending != nil ? L10nKey.reading : failure {
            y += 6
            let isError = pending == nil && failure != nil
            let lbl = DS.makeWrappingLabel(
                strings[feedbackKey],
                width: width - 8,
                size: 11.5,
                weight: .medium,
                color: isError ? .systemRed : .secondaryLabelColor
            )
            lbl.identifier = NSUserInterfaceItemIdentifier("vk.device.feedback")
            lbl.frame.origin = NSPoint(x: 4, y: y)
            addSubview(lbl)
            y += lbl.frame.height
        } else if !isAvailable {
            y += 6
            let lbl = DS.makeWrappingLabel(
                strings[.hardwareUnavailableHint],
                width: width - 8,
                size: 11.5,
                color: .secondaryLabelColor
            )
            lbl.frame.origin = NSPoint(x: 4, y: y)
            addSubview(lbl)
            y += lbl.frame.height
        }

        y += 14

        // 3. Hardware Maintenance Card
        y = addSectionHeader(strings[.sectionMaintenance], y: y, width: width)
        y = addMaintenanceCard(
            y: y,
            width: width,
            canSubmit: canSubmit,
            confirmAction: confirmAction,
            strings: strings
        )

        frame.size = NSSize(width: width, height: y)
        return y
    }

    private func addSectionHeader(_ title: String, y: CGFloat, width: CGFloat) -> CGFloat {
        let lbl = DS.makeLabel(title, size: 11.5, weight: .medium, color: .secondaryLabelColor)
        let h = ceil(lbl.intrinsicContentSize.height)
        lbl.frame = NSRect(x: 4, y: y, width: width - 8, height: h)
        addSubview(lbl)
        return y + h + 6
    }

    private func addTelemetryCard(
        y: CGFloat,
        width: CGFloat,
        snapshot: VibeKeyDeviceInfoSnapshot,
        isPowerSaving: Bool,
        isAvailable: Bool,
        canSubmit: Bool,
        deviceState: L10nKey,
        strings: VibeKeyStrings
    ) -> CGFloat {
        let card = SurfaceCardView()
        addSubview(card)

        let badge = AU05AppBadgeView(frame: NSRect(x: 12, y: 12, width: 34, height: 34))
        card.addSubview(badge)

        let refreshBtn = PillButton(title: strings[.buttonRefresh], symbol: "arrow.clockwise", style: .secondary) { [weak self] _ in
            self?.onRefresh?()
        }
        refreshBtn.identifier = NSUserInterfaceItemIdentifier("vk.device.refresh")
        refreshBtn.isEnabled = canSubmit || snapshot.receiverOnly
        let refreshW = min(114, max(78, ceil(refreshBtn.intrinsicContentSize.width)))
        refreshBtn.frame = NSRect(x: width - 12 - refreshW, y: 12, width: refreshW, height: 26)
        card.addSubview(refreshBtn)

        let textX: CGFloat = 56
        let topTextW = max(80, refreshBtn.frame.minX - textX - 10)
        let titleText = strings[.deviceName] + "  ·  " + strings[deviceState]
        let titleLbl = DS.makeLabel(titleText, size: 13, weight: .semibold, color: .labelColor)
        let titleH = ceil(titleLbl.intrinsicContentSize.height)
        titleLbl.frame = NSRect(x: textX, y: 11, width: topTextW, height: titleH)
        if titleLbl.intrinsicContentSize.width > topTextW { titleLbl.toolTip = titleText }
        card.addSubview(titleLbl)

        let presentation = VibeKeyDevicePresentation(
            snapshot: snapshot,
            isLocalPowerSaving: isPowerSaving,
            strings: strings
        )

        var cy: CGFloat = 31
        let primaryMeta: String
        if isPowerSaving {
            primaryMeta = strings[.wakeDevice]
        } else if isAvailable, let battery = snapshot.battery {
            primaryMeta = strings.labelValue(.labelBattery, strings.batteryValue(battery))
        } else if isAvailable {
            primaryMeta = strings[.panelBatteryLoading]
        } else if !snapshot.isConnected {
            primaryMeta = strings[.panelPlugIn]
        } else if snapshot.receiverOnly {
            primaryMeta = strings[.waitingForDevice]
        } else if snapshot.isDeviceOn == false {
            primaryMeta = strings[.stateDeviceOffReceiverConnected]
        } else {
            primaryMeta = presentation.panelHardwareInfoText
        }

        let meta1 = DS.makeWrappingLabel(primaryMeta, width: width - textX - 12, size: 11.5, color: .secondaryLabelColor)
        meta1.font = NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .regular)
        meta1.frame.size.height = ceil(meta1.fittingSize.height)
        meta1.frame.origin = NSPoint(x: textX, y: cy)
        card.addSubview(meta1)
        cy += meta1.frame.height

        var hardwareMetaParts: [String] = []
        if let fw = snapshot.firmwareVersion {
            hardwareMetaParts.append(strings.labelValue(.labelFirmware, fw))
        }
        if let sn = snapshot.serialNumber {
            hardwareMetaParts.append(strings.labelValue(.labelSerial, sn))
        }
        if !hardwareMetaParts.isEmpty {
            cy += 4
            let meta2 = DS.makeWrappingLabel(
                hardwareMetaParts.joined(separator: "  ·  "),
                width: width - textX - 12,
                size: 11,
                color: .secondaryLabelColor.withAlphaComponent(0.84)
            )
            meta2.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)
            meta2.frame.size.height = ceil(meta2.fittingSize.height)
            meta2.frame.origin = NSPoint(x: textX, y: cy)
            card.addSubview(meta2)
            cy += meta2.frame.height
        }

        let cardH = max(58, cy + 12)
        card.frame = NSRect(x: 0, y: y, width: width, height: cardH)
        return y + cardH
    }

    private func addHardwareControlsCard(
        y: CGFloat,
        width: CGFloat,
        config: VibeKeyConfiguration,
        snapshot: VibeKeyDeviceInfoSnapshot,
        isPowerSaving: Bool,
        isAvailable: Bool,
        canSubmit: Bool,
        strings: VibeKeyStrings
    ) -> CGFloat {
        let card = SurfaceCardView()
        addSubview(card)

        var cy: CGFloat = 0

        let ledItems = LEDMode.allCases.map {
            ($0 == .auto ? strings[.ledAutomatic] : $0.displayName(in: strings.language), DeviceSetting.led($0))
        }
        cy = addOptionRow(
            to: card,
            y: cy,
            width: width,
            label: strings[.hwLED],
            sublabel: strings[.lastSent],
            items: ledItems,
            value: .led(config.ledMode),
            isAvailable: isAvailable,
            canSubmit: canSubmit,
            identifier: "vk.device.led",
            strings: strings
        )
        card.addSubview(HairlineDivider(frame: NSRect(x: 12, y: cy, width: width - 24, height: 1)))
        cy += 1

        let standbyItems = VibeKeyHardwareOptions.standbyOptions.map {
            (strings[$0.titleKey], DeviceSetting.standby($0.seconds))
        }
        cy = addOptionRow(
            to: card,
            y: cy,
            width: width,
            label: strings[.hwStandby],
            sublabel: nil,
            items: standbyItems,
            value: snapshot.standbyTimeSeconds.map(DeviceSetting.standby),
            isAvailable: isAvailable,
            canSubmit: canSubmit,
            identifier: "vk.device.standby",
            strings: strings
        )
        card.addSubview(HairlineDivider(frame: NSRect(x: 12, y: cy, width: width - 24, height: 1)))
        cy += 1

        let sleepItems = VibeKeyHardwareOptions.sleepOptions.map {
            (strings[$0.titleKey], DeviceSetting.sleep($0.seconds))
        }
        cy = addOptionRow(
            to: card,
            y: cy,
            width: width,
            label: strings[.hwSleep],
            sublabel: nil,
            items: sleepItems,
            value: snapshot.sleepTimeSeconds.map(DeviceSetting.sleep),
            isAvailable: isAvailable,
            canSubmit: canSubmit,
            identifier: "vk.device.sleep",
            strings: strings
        )
        card.addSubview(HairlineDivider(frame: NSRect(x: 12, y: cy, width: width - 24, height: 1)))
        cy += 1

        // Keep-alive toggle row
        let rowH: CGFloat = 42
        let keepLabel = DS.makeLabel(strings[.longConnectMode], size: 12.5, weight: .regular, color: .labelColor)
        let keepH = ceil(keepLabel.intrinsicContentSize.height)
        let labelW = width - 74
        keepLabel.frame = NSRect(x: 12, y: cy + round((rowH - keepH) / 2), width: labelW, height: keepH)
        if keepLabel.intrinsicContentSize.width > labelW { keepLabel.toolTip = strings[.longConnectMode] }
        card.addSubview(keepLabel)

        let sw = NSSwitch()
        sw.identifier = NSUserInterfaceItemIdentifier("vk.device.keepAlive")
        sw.setAccessibilityLabel(strings[.longConnectMode])
        sw.state = config.longConnectedMode ? .on : .off
        sw.isEnabled = canSubmit || (snapshot.isConnected && isPowerSaving)
        sw.target = self
        sw.action = #selector(handleKeepAliveToggle(_:))
        sw.frame = NSRect(x: width - 52, y: cy + round((rowH - 24) / 2), width: 40, height: 24)
        card.addSubview(sw)
        keepAliveSwitch = sw
        cy += rowH

        card.frame = NSRect(x: 0, y: y, width: width, height: cy)
        return y + cy
    }

    private func addOptionRow(
        to card: NSView,
        y: CGFloat,
        width: CGFloat,
        label: String,
        sublabel: String?,
        items: [(String, DeviceSetting)],
        value: DeviceSetting?,
        isAvailable: Bool,
        canSubmit: Bool,
        identifier: String,
        strings: VibeKeyStrings
    ) -> CGFloat {
        let rowH: CGFloat = sublabel != nil ? 46 : 40
        let splitX = round(width * 0.45)

        if let sublabel {
            let mainLbl = DS.makeLabel(label, size: 12.5, weight: .regular, color: .labelColor)
            let mainH = ceil(mainLbl.intrinsicContentSize.height)
            mainLbl.frame = NSRect(x: 12, y: y + 8, width: splitX - 20, height: mainH)
            card.addSubview(mainLbl)

            let subLbl = DS.makeLabel(sublabel, size: 10.5, weight: .regular, color: .tertiaryLabelColor)
            let subH = ceil(subLbl.intrinsicContentSize.height)
            subLbl.frame = NSRect(x: 12, y: y + 25, width: splitX - 20, height: subH)
            card.addSubview(subLbl)
        } else {
            let mainLbl = DS.makeLabel(label, size: 12.5, weight: .regular, color: .labelColor)
            let mainH = ceil(mainLbl.intrinsicContentSize.height)
            mainLbl.frame = NSRect(x: 12, y: y + round((rowH - mainH) / 2), width: splitX - 20, height: mainH)
            if mainLbl.intrinsicContentSize.width > splitX - 20 { mainLbl.toolTip = label }
            card.addSubview(mainLbl)
        }

        let selectedText = isAvailable ? (items.first { $0.1 == value }?.0 ?? strings[.unknown]) : "—"
        let picker = ActionPickerPill(title: selectedText) { [weak self] trigger in
            let menu = NSMenu()
            for (name, setting) in items {
                menu.addItem(MenuActionItem(name, selected: setting == value) {
                    self?.onSubmitSetting?(setting)
                })
            }
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: trigger.bounds.maxY + 2), in: trigger)
        }
        picker.identifier = NSUserInterfaceItemIdentifier(identifier)
        picker.isMutedValue = !isAvailable || value == nil
        picker.isEnabled = canSubmit
        picker.toolTip = label + " · " + selectedText
        picker.setAccessibilityLabel(picker.toolTip)
        picker.frame = NSRect(x: splitX, y: y + round((rowH - 28) / 2), width: width - splitX - 12, height: 28)
        card.addSubview(picker)

        return y + rowH
    }

    private func addMaintenanceCard(
        y: CGFloat,
        width: CGFloat,
        canSubmit: Bool,
        confirmAction: HardwareConfirmAction?,
        strings: VibeKeyStrings
    ) -> CGFloat {
        let card = SurfaceCardView()
        addSubview(card)

        var cy: CGFloat = 0

        cy = addMaintenanceRow(
            to: card,
            y: cy,
            width: width,
            action: .factoryReset,
            title: strings[.buttonFactoryReset],
            triggerTitle: strings[.confirmActionReset] + "…",
            warning: strings[.resetDeviceWarning],
            symbol: "arrow.counterclockwise",
            buttonId: "vk.device.factoryReset",
            confirmId: "vk.confirm.factoryReset",
            isEnabled: canSubmit,
            isConfirming: confirmAction == .factoryReset,
            strings: strings
        )

        card.addSubview(HairlineDivider(frame: NSRect(x: 12, y: cy, width: width - 24, height: 1)))
        cy += 1

        cy = addMaintenanceRow(
            to: card,
            y: cy,
            width: width,
            action: .reboot,
            title: strings[.buttonReboot],
            triggerTitle: strings[.confirmActionRestart] + "…",
            warning: strings[.rebootWarning],
            symbol: "power",
            buttonId: "vk.device.reboot",
            confirmId: "vk.confirm.reboot",
            isEnabled: canSubmit,
            isConfirming: confirmAction == .reboot,
            strings: strings
        )

        card.frame = NSRect(x: 0, y: y, width: width, height: cy)
        return y + cy
    }

    private func addMaintenanceRow(
        to card: NSView,
        y: CGFloat,
        width: CGFloat,
        action: HardwareConfirmAction,
        title: String,
        triggerTitle: String,
        warning: String,
        symbol: String,
        buttonId: String,
        confirmId: String,
        isEnabled: Bool,
        isConfirming: Bool,
        strings: VibeKeyStrings
    ) -> CGFloat {
        let rowH: CGFloat = 42
        let iconView = NSImageView(frame: NSRect(x: 12, y: y + 13, width: 16, height: 16))
        iconView.image = DS.symbolImage(symbol, pointSize: 12.5, weight: .medium)
        iconView.contentTintColor = isEnabled ? .secondaryLabelColor : .tertiaryLabelColor
        card.addSubview(iconView)

        let btn = PillButton(title: triggerTitle, style: .secondary) { [weak self] _ in
            self?.onRequestConfirm?(isConfirming ? nil : action)
        }
        btn.identifier = NSUserInterfaceItemIdentifier(buttonId)
        btn.isEnabled = isEnabled
        let btnW = min(130, max(74, ceil(btn.intrinsicContentSize.width)))
        btn.frame = NSRect(x: width - 12 - btnW, y: y + round((rowH - 26) / 2), width: btnW, height: 26)
        card.addSubview(btn)

        let lbl = DS.makeLabel(title, size: 12.5, weight: .regular, color: isEnabled ? .labelColor : .secondaryLabelColor)
        let lblH = ceil(lbl.intrinsicContentSize.height)
        lbl.frame = NSRect(x: 36, y: y + round((rowH - lblH) / 2), width: btn.frame.minX - 46, height: lblH)
        card.addSubview(lbl)

        var nextY = y + rowH
        if isConfirming && isEnabled {
            let inset: CGFloat = 10
            let wellW = width - inset * 2
            let well = InsetWellView()
            well.tone = .danger
            well.identifier = NSUserInterfaceItemIdentifier(confirmId)

            let warnLbl = DS.makeWrappingLabel(warning, width: wellW - 24, size: 11.5, color: .labelColor)
            warnLbl.frame.origin = NSPoint(x: 12, y: 10)
            well.addSubview(warnLbl)

            let actionY = warnLbl.frame.maxY + 10
            let confirmBtn = PillButton(title: title, style: .destructive) { [weak self] _ in
                self?.onExecuteConfirm?(action)
            }
            confirmBtn.identifier = NSUserInterfaceItemIdentifier(confirmId + ".execute")
            let confirmW = min(wellW - 110, max(116, ceil(confirmBtn.intrinsicContentSize.width)))
            confirmBtn.frame = NSRect(x: wellW - 12 - confirmW, y: actionY, width: confirmW, height: 26)
            well.addSubview(confirmBtn)

            let cancelBtn = PillButton(title: strings[.cancel], style: .secondary) { [weak self] _ in
                self?.onRequestConfirm?(nil)
            }
            cancelBtn.identifier = NSUserInterfaceItemIdentifier(confirmId + ".cancel")
            let cancelW = min(94, max(68, ceil(cancelBtn.intrinsicContentSize.width)))
            cancelBtn.frame = NSRect(x: confirmBtn.frame.minX - 8 - cancelW, y: actionY, width: cancelW, height: 26)
            well.addSubview(cancelBtn)

            let wellH = actionY + 26 + 10
            well.frame = NSRect(x: inset, y: nextY, width: wellW, height: wellH)
            card.addSubview(well)
            nextY += wellH + 8
        }
        return nextY
    }

    @objc private func handleKeepAliveToggle(_ sender: NSSwitch) {
        onToggleConnectionMode?(sender.state == .on)
    }
}
