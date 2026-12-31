import AppKit
import VibeKeyCore

final class AppSettingsTabView: NSView {
    override var isFlipped: Bool { true }

    var onPermissionAction: ((VibeKeyPermission) -> Void)?
    var onSelectLanguage: ((VibeKeyLanguage?) -> Void)?
    var onRequestResetKeysConfirm: ((Bool) -> Void)?
    var onExecuteResetKeys: (() -> Void)?
    var onCheckUpdates: (() -> Void)?
    var onQuit: (() -> Void)?

    func render(
        width: CGFloat,
        permissions: [VibeKeyPermissionReport],
        languagePreference: VibeKeyLanguage?,
        isConfirmingResetKeys: Bool,
        showKeysResetNotice: Bool,
        strings: VibeKeyStrings
    ) -> CGFloat {
        subviews.forEach { $0.removeFromSuperview() }

        var y: CGFloat = 0

        // 1. System Permissions
        y = addSectionHeader(strings[.sectionPermissions], y: y, width: width)
        y = addPermissionsCard(y: y, width: width, permissions: permissions, strings: strings)
        y += 14

        // 2. General (Language)
        y = addSectionHeader(strings[.sectionGeneral], y: y, width: width)
        y = addLanguageCard(y: y, width: width, languagePreference: languagePreference, strings: strings)
        y += 14

        // 3. Key Mappings Maintenance
        y = addSectionHeader(strings[.maintenanceKeysSection], y: y, width: width)
        y = addResetKeysCard(
            y: y,
            width: width,
            isConfirming: isConfirmingResetKeys,
            strings: strings
        )

        if showKeysResetNotice {
            y += 6
            let notice = DS.makeWrappingLabel(
                strings[.keysResetConfirmation],
                width: width - 8,
                size: 11.5,
                weight: .medium,
                color: .systemGreen
            )
            notice.identifier = NSUserInterfaceItemIdentifier("vk.settings.keysResetNotice")
            notice.frame.origin = NSPoint(x: 4, y: y)
            addSubview(notice)
            y += notice.frame.height
        }

        y += 16

        // 4. App Footer (Check for Updates + Quit)
        let quitBtn = PillButton(title: strings[.quit], symbol: "power", style: .secondary) { [weak self] _ in
            self?.onQuit?()
        }
        quitBtn.identifier = NSUserInterfaceItemIdentifier("vk.settings.quit")
        let quitW = min(116, max(78, ceil(quitBtn.intrinsicContentSize.width)))
        quitBtn.frame = NSRect(x: width - quitW, y: y, width: quitW, height: 28)
        addSubview(quitBtn)

        let updateBtn = PillButton(title: strings[.buttonCheckUpdates], symbol: "arrow.down.circle", style: .secondary) { [weak self] _ in
            self?.onCheckUpdates?()
        }
        updateBtn.identifier = NSUserInterfaceItemIdentifier("vk.settings.checkUpdates")
        let updateW = min(width - quitW - 12, max(150, ceil(updateBtn.intrinsicContentSize.width)))
        updateBtn.frame = NSRect(x: 0, y: y, width: updateW, height: 28)
        addSubview(updateBtn)

        y += 28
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

    private func addPermissionsCard(
        y: CGFloat,
        width: CGFloat,
        permissions: [VibeKeyPermissionReport],
        strings: VibeKeyStrings
    ) -> CGFloat {
        let card = SurfaceCardView()
        addSubview(card)

        var cy: CGFloat = 0
        for (i, report) in permissions.enumerated() {
            if i > 0 {
                card.addSubview(HairlineDivider(frame: NSRect(x: 12, y: cy, width: width - 24, height: 1)))
                cy += 1
            }

            let perm = report.permission
            let name = perm.displayName(in: strings.language)
            let usage = perm.usageDescription(in: strings.language)
            let status = report.statusTitle(in: strings.language)

            let btnTitle = report.needsAttention ? strings[.permissionCheckAndGrant] : status
            let btn = PillButton(
                title: btnTitle,
                symbol: report.needsAttention ? nil : "checkmark.circle.fill",
                style: report.needsAttention ? .primary : .ghost
            ) { [weak self] _ in
                self?.onPermissionAction?(perm)
            }
            if !report.needsAttention {
                btn.iconTintOverride = .systemGreen
            }
            btn.identifier = NSUserInterfaceItemIdentifier("vk.perm.\(perm.rawValue)")
            let btnW = min(176, max(82, ceil(btn.intrinsicContentSize.width)))
            let actionTip = strings[report.needsAttention ? .permissionCheckAndGrant : .permissionOpenSettings]
            btn.toolTip = actionTip + " · " + usage
            btn.setAccessibilityLabel(name + " · " + status + " · " + actionTip)

            let textW = max(110, width - 12 - btnW - 24)
            let titleLbl = DS.makeLabel(name, size: 12.5, weight: .medium, color: .labelColor)
            let titleH = ceil(titleLbl.intrinsicContentSize.height)
            titleLbl.frame = NSRect(x: 12, y: cy + 10, width: textW, height: titleH)
            card.addSubview(titleLbl)

            let descLbl = DS.makeWrappingLabel(usage, width: textW, size: 11, color: .secondaryLabelColor)
            descLbl.frame.origin = NSPoint(x: 12, y: titleLbl.frame.maxY + 2)
            card.addSubview(descLbl)

            let rowH = max(50, descLbl.frame.maxY - cy + 10)
            btn.frame = NSRect(x: width - 12 - btnW, y: cy + round((rowH - 26) / 2), width: btnW, height: 26)
            card.addSubview(btn)

            cy += rowH
        }

        card.frame = NSRect(x: 0, y: y, width: width, height: cy)
        return y + cy
    }

    private func addLanguageCard(
        y: CGFloat,
        width: CGFloat,
        languagePreference: VibeKeyLanguage?,
        strings: VibeKeyStrings
    ) -> CGFloat {
        let card = SurfaceCardView()
        addSubview(card)

        let rowH: CGFloat = 44
        let iconView = NSImageView(frame: NSRect(x: 12, y: 14, width: 16, height: 16))
        iconView.image = DS.symbolImage("globe", pointSize: 13, weight: .medium)
        iconView.contentTintColor = .secondaryLabelColor
        card.addSubview(iconView)

        let splitX = round(width * 0.45)
        let lbl = DS.makeLabel(strings[.language], size: 12.5, weight: .regular, color: .labelColor)
        let lblH = ceil(lbl.intrinsicContentSize.height)
        lbl.frame = NSRect(x: 36, y: round((rowH - lblH) / 2), width: splitX - 44, height: lblH)
        card.addSubview(lbl)

        let selected = languagePreference?.nativeName ?? strings[.languageSystem]
        let picker = ActionPickerPill(title: selected) { [weak self] trigger in
            let menu = NSMenu()
            menu.addItem(MenuActionItem(strings[.languageSystem], selected: languagePreference == nil) {
                self?.onSelectLanguage?(nil)
            })
            menu.addItem(.separator())
            for lang in VibeKeyLanguage.allCases {
                menu.addItem(MenuActionItem(lang.nativeName, selected: languagePreference == lang) {
                    self?.onSelectLanguage?(lang)
                })
            }
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: trigger.bounds.maxY + 2), in: trigger)
        }
        picker.identifier = NSUserInterfaceItemIdentifier("vk.settings.language")
        picker.setAccessibilityLabel(strings[.language] + " · " + selected)
        picker.frame = NSRect(x: splitX, y: round((rowH - 28) / 2), width: width - splitX - 12, height: 28)
        card.addSubview(picker)

        card.frame = NSRect(x: 0, y: y, width: width, height: rowH)
        return y + rowH
    }

    private func addResetKeysCard(
        y: CGFloat,
        width: CGFloat,
        isConfirming: Bool,
        strings: VibeKeyStrings
    ) -> CGFloat {
        let card = SurfaceCardView()
        addSubview(card)

        let rowH: CGFloat = 44
        let iconView = NSImageView(frame: NSRect(x: 12, y: 14, width: 16, height: 16))
        iconView.image = DS.symbolImage("arrow.uturn.backward", pointSize: 12.5, weight: .medium)
        iconView.contentTintColor = .secondaryLabelColor
        card.addSubview(iconView)

        let btn = PillButton(title: strings[.confirmActionReset] + "…", style: .secondary) { [weak self] _ in
            self?.onRequestResetKeysConfirm?(!isConfirming)
        }
        btn.identifier = NSUserInterfaceItemIdentifier("vk.settings.resetKeys")
        let btnW = min(130, max(74, ceil(btn.intrinsicContentSize.width)))
        btn.frame = NSRect(x: width - 12 - btnW, y: round((rowH - 26) / 2), width: btnW, height: 26)
        card.addSubview(btn)

        let lbl = DS.makeLabel(strings[.buttonResetKeys], size: 12.5, weight: .regular, color: .labelColor)
        let lblH = ceil(lbl.intrinsicContentSize.height)
        lbl.frame = NSRect(x: 36, y: round((rowH - lblH) / 2), width: btn.frame.minX - 46, height: lblH)
        card.addSubview(lbl)

        var cy = rowH
        if isConfirming {
            let inset: CGFloat = 10
            let wellW = width - inset * 2
            let well = InsetWellView()
            well.tone = .danger
            well.identifier = NSUserInterfaceItemIdentifier("vk.confirm.resetKeys")

            let warnLbl = DS.makeWrappingLabel(strings[.resetKeyWarning], width: wellW - 24, size: 11.5, color: .labelColor)
            warnLbl.frame.origin = NSPoint(x: 12, y: 10)
            well.addSubview(warnLbl)

            let actionY = warnLbl.frame.maxY + 10
            let confirmBtn = PillButton(title: strings[.buttonResetKeys], style: .destructive) { [weak self] _ in
                self?.onExecuteResetKeys?()
            }
            confirmBtn.identifier = NSUserInterfaceItemIdentifier("vk.confirm.resetKeys.execute")
            let confirmW = min(wellW - 110, max(124, ceil(confirmBtn.intrinsicContentSize.width)))
            confirmBtn.frame = NSRect(x: wellW - 12 - confirmW, y: actionY, width: confirmW, height: 26)
            well.addSubview(confirmBtn)

            let cancelBtn = PillButton(title: strings[.cancel], style: .secondary) { [weak self] _ in
                self?.onRequestResetKeysConfirm?(false)
            }
            cancelBtn.identifier = NSUserInterfaceItemIdentifier("vk.confirm.resetKeys.cancel")
            let cancelW = min(94, max(68, ceil(cancelBtn.intrinsicContentSize.width)))
            cancelBtn.frame = NSRect(x: confirmBtn.frame.minX - 8 - cancelW, y: actionY, width: cancelW, height: 26)
            well.addSubview(cancelBtn)

            let wellH = actionY + 26 + 10
            well.frame = NSRect(x: inset, y: cy, width: wellW, height: wellH)
            card.addSubview(well)
            cy += wellH + 8
        }

        card.frame = NSRect(x: 0, y: y, width: width, height: cy)
        return y + cy
    }
}
