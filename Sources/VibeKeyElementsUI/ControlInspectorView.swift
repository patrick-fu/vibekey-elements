import AppKit
import VibeKeyCore

enum InlineEditorMode: Equatable {
    case shortcut(MappingSlot)
    case shellCommand(MappingSlot)

    var slot: MappingSlot {
        switch self {
        case let .shortcut(s), let .shellCommand(s): return s
        }
    }

    var isCommand: Bool {
        if case .shellCommand = self { return true }
        return false
    }
}

final class ControlInspectorView: NSView {
    override var isFlipped: Bool { true }

    var onAssignAction: ((ActionConfig?, MappingSlot) -> Void)?
    var onOpenEditor: ((InlineEditorMode) -> Void)?
    var onCloseEditor: (() -> Void)?
    var onTogglePressHelp: (() -> Void)?
    var onDraftTextChanged: ((String) -> Void)?

    private(set) weak var activeRecorderField: ShortcutRecorderField?
    private(set) weak var activeTextField: NSTextField?
    private(set) var computedHeight: CGFloat = 128

    private var config = VibeKeyConfiguration()
    private var strings: VibeKeyStrings = .current
    private var selectedControl: InputControl = .topButton
    private var editorMode: InlineEditorMode?
    private var showPressHelp = false
    private var validationError: String?
    private var draftText: String = ""

    func render(
        width: CGFloat,
        config: VibeKeyConfiguration,
        strings: VibeKeyStrings,
        selectedControl: InputControl,
        editorMode: InlineEditorMode?,
        showPressHelp: Bool,
        draftText: String,
        validationError: String?
    ) -> CGFloat {
        if superview != nil, frame.width == width, self.strings == strings,
           self.selectedControl == selectedControl, self.editorMode == editorMode,
           self.showPressHelp == showPressHelp, self.draftText == draftText,
           self.config.action(for: selectedControl) == config.action(for: selectedControl),
           self.config.longPressAction(for: selectedControl) == config.longPressAction(for: selectedControl) {
            return computedHeight
        }

        self.config = config
        self.strings = strings
        self.selectedControl = selectedControl
        self.editorMode = editorMode
        self.showPressHelp = showPressHelp
        self.draftText = draftText
        self.validationError = validationError

        subviews.forEach { $0.removeFromSuperview() }
        activeRecorderField = nil
        activeTextField = nil

        let card = SurfaceCardView()
        addSubview(card)

        var y: CGFloat = 0

        // 1. Inspector Header (36px)
        let headerH: CGFloat = 36
        let badge = MiniControlBadge(frame: NSRect(x: 12, y: 8, width: 22, height: 20))
        badge.control = selectedControl
        card.addSubview(badge)

        let titleRightReserve: CGFloat = selectedControl.supportsLongPress ? 38 : 12
        let titleLabel = DS.makeLabel(
            selectedControl.displayName(in: strings.language),
            size: 13,
            weight: .semibold,
            color: .labelColor
        )
        titleLabel.identifier = NSUserInterfaceItemIdentifier("vk.inspector.title")
        let titleH = ceil(titleLabel.intrinsicContentSize.height)
        titleLabel.frame = NSRect(x: 42, y: round((headerH - titleH) / 2), width: width - 42 - titleRightReserve, height: titleH)
        card.addSubview(titleLabel)

        if selectedControl.supportsLongPress {
            let infoBtn = PillButton(title: "", symbol: "info.circle", style: .ghost) { [weak self] _ in
                self?.onTogglePressHelp?()
            }
            infoBtn.identifier = NSUserInterfaceItemIdentifier("vk.inspector.pressHelpToggle")
            infoBtn.isToggledOn = showPressHelp
            infoBtn.toolTip = strings[.pressHelpToggle]
            infoBtn.setAccessibilityLabel(strings[.pressHelpToggle])
            infoBtn.frame = NSRect(x: width - 34, y: 5, width: 26, height: 26)
            card.addSubview(infoBtn)
        }
        y = headerH

        let headerDiv = HairlineDivider(frame: NSRect(x: 12, y: y, width: width - 24, height: 1))
        card.addSubview(headerDiv)
        y += 1

        // 2. Action rows
        let shortSlot = MappingSlot(control: selectedControl, long: false)
        y = addActionRow(
            to: card,
            y: y,
            width: width,
            label: selectedControl.supportsLongPress ? strings[.mappingHeaderShortPress] : strings[.turnAction],
            slot: shortSlot,
            pickerId: "vk.picker.short"
        )

        if let editorMode, editorMode.slot == shortSlot {
            y = addInlineEditorTray(to: card, y: y, width: width, mode: editorMode)
        }

        if selectedControl.supportsLongPress {
            let rowDiv = HairlineDivider(frame: NSRect(x: 12, y: y, width: width - 24, height: 1))
            card.addSubview(rowDiv)
            y += 1

            let longSlot = MappingSlot(control: selectedControl, long: true)
            y = addActionRow(
                to: card,
                y: y,
                width: width,
                label: strings[.mappingHeaderLongPress],
                slot: longSlot,
                pickerId: "vk.picker.long"
            )

            if let editorMode, editorMode.slot == longSlot {
                y = addInlineEditorTray(to: card, y: y, width: width, mode: editorMode)
            }

            if showPressHelp {
                y = addPressHelpCallout(to: card, y: y, width: width)
            }
        }

        y += 4
        card.frame = NSRect(x: 0, y: 0, width: width, height: y)
        computedHeight = y
        frame.size = NSSize(width: width, height: y)
        return y
    }

    private func addActionRow(
        to card: NSView,
        y: CGFloat,
        width: CGFloat,
        label: String,
        slot: MappingSlot,
        pickerId: String
    ) -> CGFloat {
        let rowH: CGFloat = 42
        let labelW: CGFloat = min(148, max(108, round(width * 0.30)))
        let lbl = DS.makeLabel(label, size: 12.5, weight: .medium, color: .secondaryLabelColor)
        let lblH = ceil(lbl.intrinsicContentSize.height)
        lbl.frame = NSRect(x: 12, y: y + round((rowH - lblH) / 2), width: labelW, height: lblH)
        if lbl.intrinsicContentSize.width > labelW { lbl.toolTip = label }
        card.addSubview(lbl)

        let action = slot.action(in: config)
        let actionTitle = action.map { DS.actionName($0, long: slot.long, strings: strings) } ?? strings[.configure]

        let quickBtnSize: CGFloat = 28
        let quickGap: CGFloat = 5
        let showClear = slot.long && action != nil
        let rightControlsW = quickBtnSize * 2 + quickGap

        let pickerX = 12 + labelW + 8
        let pickerW = max(110, width - pickerX - 12 - rightControlsW - 6)

        let picker = ActionPickerPill(title: actionTitle, symbol: DS.actionSymbol(for: action)) { [weak self] sender in
            self?.showActionMenu(for: slot, at: sender)
        }
        picker.identifier = NSUserInterfaceItemIdentifier(pickerId)
        picker.isMutedValue = action == nil
        picker.isEmphasized = editorMode?.slot == slot
        picker.trailingAccessoryReserve = showClear ? 22 : 0
        picker.toolTip = slot.title(strings) + " · " + actionTitle
        picker.setAccessibilityLabel(picker.toolTip)
        picker.frame = NSRect(x: pickerX, y: y + round((rowH - 28) / 2), width: pickerW, height: 28)
        card.addSubview(picker)

        if showClear {
            let clearBtn = PillButton(title: "", symbol: "xmark.circle.fill", style: .ghost) { [weak self] _ in
                self?.onAssignAction?(nil, slot)
            }
            clearBtn.identifier = NSUserInterfaceItemIdentifier("vk.clearLong")
            clearBtn.cornerRadius = 5
            clearBtn.iconTintOverride = DS.adaptive(
                light: NSColor.black.withAlphaComponent(0.30),
                dark: NSColor.white.withAlphaComponent(0.36)
            )
            clearBtn.toolTip = strings[.buttonClearLongPress]
            clearBtn.setAccessibilityLabel(strings[.buttonClearLongPress])
            clearBtn.frame = NSRect(x: picker.frame.maxX - 40, y: y + round((rowH - 20) / 2), width: 20, height: 20)
            card.addSubview(clearBtn)
        }

        var rx = width - 12 - quickBtnSize
        let isCmdEditing = editorMode == .shellCommand(slot)
        let isKeyEditing = editorMode == .shortcut(slot)

        let cmdBtn = PillButton(title: "", symbol: "terminal", style: .iconWell) { [weak self] _ in
            guard let self else { return }
            if self.editorMode == .shellCommand(slot) {
                self.onCloseEditor?()
            } else {
                self.onOpenEditor?(.shellCommand(slot))
            }
        }
        cmdBtn.identifier = NSUserInterfaceItemIdentifier(slot.long ? "vk.editCmd.long" : "vk.editCmd.short")
        cmdBtn.isToggledOn = isCmdEditing
        cmdBtn.toolTip = strings[.shellAction]
        cmdBtn.setAccessibilityLabel(strings[.shellAction])
        cmdBtn.frame = NSRect(x: rx, y: y + round((rowH - quickBtnSize) / 2), width: quickBtnSize, height: quickBtnSize)
        card.addSubview(cmdBtn)
        rx -= (quickBtnSize + quickGap)

        let keyBtn = PillButton(title: "", symbol: "keyboard", style: .iconWell) { [weak self] _ in
            guard let self else { return }
            if self.editorMode == .shortcut(slot) {
                self.onCloseEditor?()
            } else {
                self.onOpenEditor?(.shortcut(slot))
            }
        }
        keyBtn.identifier = NSUserInterfaceItemIdentifier(slot.long ? "vk.editKey.long" : "vk.editKey.short")
        keyBtn.isToggledOn = isKeyEditing
        keyBtn.toolTip = strings[.recordAction]
        keyBtn.setAccessibilityLabel(strings[.recordAction])
        keyBtn.frame = NSRect(x: rx, y: y + round((rowH - quickBtnSize) / 2), width: quickBtnSize, height: quickBtnSize)
        card.addSubview(keyBtn)

        return y + rowH
    }

    private func addInlineEditorTray(
        to card: NSView,
        y: CGFloat,
        width: CGFloat,
        mode: InlineEditorMode
    ) -> CGFloat {
        let slot = mode.slot
        let isCommand = mode.isCommand
        let trayInset: CGFloat = 10
        let trayW = width - trayInset * 2
        let tray = InsetWellView()
        tray.tone = .neutral
        tray.identifier = NSUserInterfaceItemIdentifier(isCommand ? "vk.editor.command" : "vk.editor.shortcut")

        var ty: CGFloat = 10

        let headerTitle = strings[isCommand ? .shellAction : .recordAction] + " · " + slot.title(strings)
        let headerLbl = DS.makeLabel(headerTitle, size: 11.5, weight: .semibold, color: .secondaryLabelColor)
        let headerH = ceil(headerLbl.intrinsicContentSize.height)
        headerLbl.frame = NSRect(x: 12, y: ty, width: trayW - 24, height: headerH)
        tray.addSubview(headerLbl)
        ty += headerH + 8

        let field = NSTextField()
        field.font = .monospacedSystemFont(ofSize: 12.5, weight: .regular)
        field.bezelStyle = .roundedBezel
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        field.stringValue = draftText
        field.placeholderString = isCommand ? "open -a Terminal" : "⌘ Shift T  /  WheelUp"
        field.identifier = NSUserInterfaceItemIdentifier("vk.editor.field")
        field.setAccessibilityLabel(strings[isCommand ? .shellAction : .recordAction])
        field.delegate = self
        activeTextField = field

        var recorderRef: ShortcutRecorderField?
        if !isCommand {
            let recorder = ShortcutRecorderField(
                displayText: draftText.isEmpty ? strings[.recorderPrompt] : draftText,
                strings: strings,
                allowStandaloneModifier: slot.long
            )
            recorder.identifier = NSUserInterfaceItemIdentifier("vk.editor.recorder")
            recorder.frame = NSRect(x: 12, y: ty, width: trayW - 24, height: 32)
            recorder.onRecorded = { [weak self, weak field] action in
                let encoded = ActionConfigTextCodec.encode(action)
                field?.stringValue = encoded
                self?.draftText = encoded
                self?.onDraftTextChanged?(encoded)
            }
            tray.addSubview(recorder)
            activeRecorderField = recorder
            recorderRef = recorder
            ty += 38
        }

        if isCommand {
            let prefix = DS.makeLabel("$", size: 13, weight: .semibold, color: .secondaryLabelColor)
            prefix.font = .monospacedSystemFont(ofSize: 13, weight: .semibold)
            prefix.frame = NSRect(x: 14, y: ty + 5, width: 14, height: 18)
            tray.addSubview(prefix)
            field.frame = NSRect(x: 30, y: ty, width: trayW - 42, height: 28)
        } else {
            field.frame = NSRect(x: 12, y: ty, width: trayW - 24, height: 28)
        }
        tray.addSubview(field)
        ty += 34

        let hintText = validationError ?? strings[isCommand ? .shellHelp : .inputHint]
        let hintColor: NSColor = validationError != nil ? .systemRed : .secondaryLabelColor
        let hintLbl = DS.makeWrappingLabel(hintText, width: trayW - 24, size: 11, color: hintColor)
        hintLbl.identifier = NSUserInterfaceItemIdentifier("vk.editor.hint")
        hintLbl.frame.origin = NSPoint(x: 12, y: ty)
        tray.addSubview(hintLbl)
        ty += hintLbl.frame.height + 10

        let btnH: CGFloat = 26
        let saveW = min(104, max(74, ceil(PillButton(title: strings[.save], style: .primary) { _ in }.intrinsicContentSize.width)))
        let cancelW = min(104, max(74, ceil(PillButton(title: strings[.cancel], style: .secondary) { _ in }.intrinsicContentSize.width)))

        let saveBtn = PillButton(title: strings[.save], style: .primary) { [weak self, weak field] _ in
            guard let self else { return }
            let raw = (field?.stringValue ?? self.draftText).trimmingCharacters(in: .whitespacesAndNewlines)
            self.commitEditor(raw: raw, mode: mode)
        }
        saveBtn.identifier = NSUserInterfaceItemIdentifier("vk.editor.save")
        saveBtn.keyEquivalent = "\r"
        saveBtn.frame = NSRect(x: trayW - 12 - saveW, y: ty, width: saveW, height: btnH)
        tray.addSubview(saveBtn)

        let cancelBtn = PillButton(title: strings[.cancel], style: .secondary) { [weak self] _ in
            self?.onCloseEditor?()
        }
        cancelBtn.identifier = NSUserInterfaceItemIdentifier("vk.editor.cancel")
        cancelBtn.frame = NSRect(x: saveBtn.frame.minX - 8 - cancelW, y: ty, width: cancelW, height: btnH)
        tray.addSubview(cancelBtn)

        if !isCommand {
            let fnBtn = PillButton(title: strings[.useFn], style: .secondary) { [weak self, weak field, weak recorderRef] _ in
                recorderRef?.stopRecordingSilently()
                field?.stringValue = "Fn"
                recorderRef?.title = "Fn"
                self?.draftText = "Fn"
                self?.onDraftTextChanged?("Fn")
            }
            fnBtn.identifier = NSUserInterfaceItemIdentifier("vk.editor.useFn")
            let fnW = min(110, max(74, ceil(fnBtn.intrinsicContentSize.width)))
            fnBtn.frame = NSRect(x: 12, y: ty, width: fnW, height: btnH)
            tray.addSubview(fnBtn)
        }

        ty += btnH + 10
        tray.frame = NSRect(x: trayInset, y: y + 2, width: trayW, height: ty)
        card.addSubview(tray)
        return tray.frame.maxY + 6
    }

    private func addPressHelpCallout(to card: NSView, y: CGFloat, width: CGFloat) -> CGFloat {
        let inset: CGFloat = 10
        let wellW = width - inset * 2
        let well = InsetWellView()
        well.tone = .accent
        well.identifier = NSUserInterfaceItemIdentifier("vk.inspector.pressHelp")

        let text = DS.makeWrappingLabel(strings[.pressHelp], width: wellW - 24, size: 11.5, color: .labelColor)
        text.frame.origin = NSPoint(x: 12, y: 9)
        well.addSubview(text)

        let h = text.frame.height + 18
        well.frame = NSRect(x: inset, y: y + 2, width: wellW, height: h)
        card.addSubview(well)
        return well.frame.maxY + 6
    }

    private func commitEditor(raw: String, mode: InlineEditorMode) {
        let slot = mode.slot
        if mode.isCommand {
            if !raw.isEmpty {
                onAssignAction?(.shellCommand(command: raw), slot)
            } else {
                showInlineError()
            }
        } else {
            if let parsed = try? ActionConfigTextCodec.parse(raw, allowStandaloneModifier: slot.long),
               !parsed.isShellCommandOnly {
                onAssignAction?(parsed, slot)
            } else {
                showInlineError()
            }
        }
    }

    private func showInlineError() {
        validationError = strings[.customInvalidTitle]
        if let hint = subviews.first?.subviews
            .compactMap({ $0 as? InsetWellView })
            .first?
            .subviews
            .first(where: { $0.identifier?.rawValue == "vk.editor.hint" }) as? NSTextField {
            hint.stringValue = strings[.customInvalidTitle]
            hint.textColor = .systemRed
        }
    }

    private func showActionMenu(for slot: MappingSlot, at trigger: NSView) {
        let menu = NSMenu()
        let current = slot.action(in: config)
        let custom = DS.isCustomAction(current)

        menu.addItem(MenuActionItem(
            strings[.recordAction] + "…",
            symbol: "keyboard",
            selected: custom && !DS.isShellCommand(current)
        ) { [weak self] in
            self?.onOpenEditor?(.shortcut(slot))
        })
        menu.addItem(MenuActionItem(
            strings[.shellAction] + "…",
            symbol: "terminal",
            selected: DS.isShellCommand(current)
        ) { [weak self] in
            self?.onOpenEditor?(.shellCommand(slot))
        })
        menu.addItem(.separator())

        if slot.long {
            menu.addItem(MenuActionItem(strings[.noLong], selected: current == nil) { [weak self] in
                self?.onAssignAction?(nil, slot)
            })
        }

        let orderedPresets = [PresetAction.none] + PresetAction.allCases.filter { $0 != .none }
        for preset in orderedPresets {
            if [.fn, .selectAll, .playPause].contains(preset) {
                menu.addItem(.separator())
            }
            let action = preset.actionConfig
            var label = preset.displayName(in: strings.language)
            if slot.long {
                let behavior: L10nKey = ActionPerformer.supportsHold(action) ? .hold : .singleTap
                label = preset == .none ? strings[.ignoreLong] : label + "  ·  " + strings[behavior]
            }
            menu.addItem(MenuActionItem(label, selected: action == current) { [weak self] in
                self?.onAssignAction?(action, slot)
            })
        }

        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: trigger.bounds.maxY + 2), in: trigger)
    }
}

extension ControlInspectorView: NSTextFieldDelegate {
    func controlTextDidChange(_ obj: Notification) {
        guard let field = obj.object as? NSTextField else { return }
        draftText = field.stringValue
        onDraftTextChanged?(field.stringValue)
    }
}

private extension ActionConfig {
    var isShellCommandOnly: Bool {
        if case .shellCommand = self { return true }
        return false
    }
}
