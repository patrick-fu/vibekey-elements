import AppKit
import VibeKeyCore

struct MappingSlot {
    let control: InputControl
    let long: Bool

    func action(in config: VibeKeyConfiguration) -> ActionConfig? {
        long ? config.longPressAction(for: control) : config.action(for: control)
    }

    func title(_ strings: VibeKeyStrings) -> String {
        let key = control.displayName(in: strings.language)
        guard control.supportsLongPress else { return key }
        return key + " · " + strings[long ? .mappingHeaderLongPress : .mappingHeaderShortPress]
    }
}

extension SettingsViewController {
    func actionName(_ action: ActionConfig, long: Bool) -> String {
        let name: String
        switch PresetAction.allCases.first(where: { $0.actionConfig == action }) {
        case .some(.fn): name = "Fn"
        case .some(.none) where long: name = strings[.ignoreLongShort]
        case .some(.enter): name = strings[.keyReturn]
        case .some(.cmdDelete): name = strings[.keyDelete]
        case .some(.scrollUp): name = strings[.wheelUp]
        case .some(.scrollDown): name = strings[.wheelDown]
        case let .some(preset): name = preset.displayName(in: strings.language)
        case nil:
            if case .shellCommand = action { return strings[.shellAction] }
            name = ActionConfigTextCodec.encode(action).replacingOccurrences(of: " ", with: "")
        }
        return long && ActionPerformer.supportsHold(action) ? strings[.hold] + " " + name : name
    }

    func mappings(_ page: PanelCanvas) {
        let first: CGFloat = strings.language == .simplifiedChinese ? 130 : 144
        let cell = floor((page.width - first - 24) / 2)
        page.section(strings[.mappingHeaderControl])
        let top = page.y - 16
        page.label(strings[.mappingHeaderShortPress], first + 8, top, cell - 8, size: 12, color: .secondaryLabelColor)
        let heading = strings[.mappingHeaderLongPress]
        let helpWidth = ceil((heading as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 12)]).width) + 22
        let help = page.button(heading, first + cell + 8, top, min(cell - 8, helpWidth), symbol: "info.circle") { [weak self] _ in
            self?.showPressHelp()
        }
        help.isBordered = false
        help.alignment = .left
        help.imagePosition = .imageTrailing
        help.font = .systemFont(ofSize: 12)
        help.contentTintColor = .secondaryLabelColor
        help.toolTip = strings[.pressHelp]

        let keys: [(InputControl, L10nKey)] = [
            (.topButton, .keyTop), (.middleButton, .keyMiddle), (.bottomButton, .keyBottom), (.knobPress, .pressKnob)
        ]
        page.surface(48 * 4)
        for (i, key) in keys.enumerated() {
            if i > 0 { page.divider() }
            let center = page.y + 24
            if key.0 == .knobPress {
                page.add(symbol("dial.medium"), 30, center - 10, 22, 20)
            } else {
                let cap = page.label(key.0.displayLabel, 28, center, 26, size: 11, weight: .semibold, color: .secondaryLabelColor)
                cap.alignment = .center
                cap.wantsLayer = true
                cap.layer?.cornerRadius = 5
                cap.layer?.borderWidth = 1
                cap.layer?.borderColor = NSColor.separatorColor.cgColor
                cap.frame.size.height += 4
            }
            page.label(strings[key.1], 62, center, first - 62, weight: .medium)
            mappingButton(page, key.0, long: false, x: first, w: cell)
            mappingButton(page, key.0, long: true, x: first + cell, w: cell)
            if isTesting { trialRow(page, key.0, x: 16, w: page.width - 32) }
            page.y += 48
        }

        page.section(strings[.turnKnob])
        page.surface(48)
        let half = (page.width - 32) / 2
        let split = NSBox()
        split.boxType = .separator
        page.add(split, 16 + half, page.y + 11, 1, 26)
        for (i, control) in [InputControl.knobLeft, .knobRight].enumerated() {
            let x = 16 + CGFloat(i) * half
            page.add(symbol(i == 0 ? "arrow.counterclockwise" : "arrow.clockwise"), x + 12, page.y + 14, 20, 20)
            let labelWidth: CGFloat = strings.language == .french ? 58 : 44
            page.label(strings[i == 0 ? .turnLeft : .turnRight], x + 38, page.y + 24, labelWidth, weight: .medium)
            mappingButton(page, control, long: false, x: x + 38 + labelWidth, w: half - 46 - labelWidth)
            if isTesting { trialRow(page, control, x: x, w: half) }
        }
        page.y += 48
    }

    private func mappingButton(_ page: PanelCanvas, _ key: InputControl, long: Bool, x: CGFloat, w: CGFloat) {
        let slot = MappingSlot(control: key, long: long)
        let action = slot.action(in: config)
        let title = action.map { actionName($0, long: long) } ?? (isTesting ? "—" : "＋ " + strings[.configure])
        let color: NSColor = action == nil && !isTesting ? .controlAccentColor : .labelColor
        if isTesting {
            page.label(title, x + 8, page.y + 24, w - 12)
            return
        }
        let button = page.button(title, x, page.y + 24, w) { [weak self] sender in
            self?.showActions(for: slot, at: sender)
        }
        button.identifier = .init((long ? "vibekey.long." : "") + key.rawValue)
        button.isBordered = false
        button.alignment = .left
        button.font = .systemFont(ofSize: 13)
        button.contentTintColor = color
        button.frame = button.frame.insetBy(dx: 8, dy: -2)
        button.lineBreakMode = .byTruncatingTail
        button.toolTip = slot.title(strings) + " · " + title
        button.setAccessibilityLabel(button.toolTip)
        if action != nil {
            button.image = NSImage(systemSymbolName: "chevron.down", accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(pointSize: 9, weight: .medium))
            button.imagePosition = .imageTrailing
        }
    }

    private func showActions(for slot: MappingSlot, at button: NSButton) {
        let menu = NSMenu()
        let current = slot.action(in: config)
        let custom = current.map { action in !PresetAction.allCases.contains { $0.actionConfig == action } } ?? false
        for command in [false, true] {
            let selected = custom && current?.isCommand == command
            let item = PanelMenuItem(strings[command ? .shellAction : .recordAction] + "…", selected: selected) { [weak self] in
                self?.edit(slot, command: command)
            }
            item.image = NSImage(systemSymbolName: command ? "terminal" : "keyboard", accessibilityDescription: nil)
            menu.addItem(item)
        }
        menu.addItem(.separator())
        if slot.long {
            menu.addItem(PanelMenuItem(strings[.noLong], selected: current == nil) { [weak self] in self?.assign(nil, to: slot) })
        }
        for preset in [PresetAction.none] + PresetAction.allCases.filter({ $0 != .none }) {
            if [.fn, .selectAll, .playPause].contains(preset) { menu.addItem(.separator()) }
            let action = preset.actionConfig
            var label = preset.displayName(in: strings.language)
            if slot.long {
                let behavior: L10nKey = ActionPerformer.supportsHold(action) ? .hold : .singleTap
                label = preset == .none ? strings[.ignoreLong] : label + "  ·  " + strings[behavior]
            }
            menu.addItem(PanelMenuItem(label, selected: action == current) { [weak self] in self?.assign(action, to: slot) })
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY), in: button)
    }

    private func edit(_ slot: MappingSlot, command: Bool) {
        let page = PanelCanvas(frame: canvasFrame)
        backHeader(page, title: slot.title(strings))
        let action = slot.action(in: config)
        let field = NSTextField()
        field.placeholderString = command ? strings[.shellAction] : "⌘ Shift T  /  WheelUp"
        field.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true
        let currentPreset = PresetAction.allCases.contains { $0.actionConfig == action }
        if let action, !currentPreset {
            if case let .shellCommand(value) = action {
                if command { field.stringValue = value }
            } else if !command {
                field.stringValue = ActionConfigTextCodec.encode(action)
            }
        }
        let recorder = ShortcutRecorderField(displayText: strings[.recorderPrompt], strings: strings, allowStandaloneModifier: slot.long)
        page.section(strings[command ? .shellAction : .recordAction])
        if !command {
            page.add(recorder, 20, page.y, page.width - 40, 38)
            page.y += 46
        }
        page.add(field, 20, page.y, page.width - 40, 26)
        page.y += 34
        page.message(strings[command ? .shellHelp : .inputHint], color: .secondaryLabelColor, inset: 20)
        page.y += 18
        let warning = page.label("", 20, page.y, page.width - 40, color: .systemRed)
        page.y += 34
        let save = page.button(strings[.save], page.width - 114, page.y, 94) { [weak self, weak field, weak warning] _ in
            guard let self, let text = field?.stringValue.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
            if command, !text.isEmpty {
                self.assign(.shellCommand(command: text), to: slot)
            } else if !command, let input = try? ActionConfigTextCodec.parse(text, allowStandaloneModifier: slot.long),
                      !input.isCommand {
                self.assign(input, to: slot)
            } else {
                warning?.stringValue = self.strings[.customInvalidTitle]
            }
        }
        save.keyEquivalent = "\r"
        page.button(strings[.cancel], page.width - 216, page.y, 94) { [weak self] _ in self?.showHome() }
        if !command {
            recorder.onRecorded = { [weak field] action in field?.stringValue = ActionConfigTextCodec.encode(action) }
            page.button(strings[.useFn], 20, page.y, 120) { [weak field, weak recorder] _ in
                field?.stringValue = "Fn"
                recorder?.title = "Fn"
            }
        }
        page.y += 24
        present(page, screen: .editor)
        view.window?.makeFirstResponder(command ? field : recorder)
    }
}

private extension ActionConfig {
    var isCommand: Bool {
        if case .shellCommand = self { return true }
        return false
    }
}
