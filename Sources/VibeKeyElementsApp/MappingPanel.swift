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
        let row = PanelCanvas.row
        let first: CGFloat = strings.language == .english ? 140 : 130
        let cell = floor((page.width - first - 22) / 2)
        let top = page.y + 15
        page.label(strings[.mappingHeaderControl], 28, top, first - 32, size: 12, weight: .medium, color: .secondaryLabelColor)
        page.label(strings[.mappingHeaderShortPress], first + 6, top, cell - 8, size: 12, weight: .medium, color: .secondaryLabelColor)
        let heading = page.label(strings[.mappingHeaderLongPress], first + cell + 6, top, cell - 25,
                                 size: 12, weight: .medium, color: .secondaryLabelColor)
        let x = heading.frame.minX + min(heading.frame.width, ceil(heading.intrinsicContentSize.width))
        let help = page.button("", x, top, 23, symbol: "info.circle") { [weak self] _ in self?.showPressHelp() }
        help.isBordered = false
        help.contentTintColor = .secondaryLabelColor
        help.toolTip = strings[.pressHelp]
        help.setAccessibilityLabel(strings[.mappingHeaderLongPress])
        help.setAccessibilityHelp(help.toolTip)
        page.y += 30

        let keys: [(InputControl, L10nKey)] = [
            (.topButton, .keyTop), (.middleButton, .keyMiddle), (.bottomButton, .keyBottom), (.knobPress, .pressKnob)
        ]
        let turns = [InputControl.knobLeft, .knobRight]
        let half = (page.width - 32) / 2
        let turnInset: CGFloat = strings.language == .french ? 96 : 81
        let stackTurns = turns.contains { control in
            let title = actionName(config.action(for: control), long: false)
            return (title as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 12)]).width > half - turnInset - 36
        }
        page.surface(row * (stackTurns ? 6 : 5) + 4)
        page.y += 2
        for (i, key) in keys.enumerated() {
            if i > 0 { page.divider() }
            let center = page.y + row / 2
            let cap = page.add(DeviceKey(), 28, center - 11, 28, 22)
            cap.key = key.0
            let label = page.label(strings[key.1], 62, center, first - 58, weight: .medium)
            label.setAccessibilityLabel(key.0.displayName(in: strings.language))
            mappingButton(page, key.0, long: false, x: first, w: cell)
            mappingButton(page, key.0, long: true, x: first + cell, w: cell)
            if isTesting { trialRow(page, key.0, x: 18, w: page.width - 36) }
            page.y += row
        }

        page.divider()
        if !stackTurns {
            let split = NSBox()
            split.boxType = .separator
            page.add(split, 16 + half, page.y + 10, 1, row - 20)
        }
        for (i, control) in turns.enumerated() {
            if stackTurns && i > 0 { page.y += row; page.divider() }
            let x = stackTurns ? 16 : 16 + CGFloat(i) * half
            let width = stackTurns ? page.width - 32 : half
            let icon = page.add(symbol(i == 0 ? "arrow.counterclockwise" : "arrow.clockwise"), x + 14, page.y + row / 2 - 9, 20, 18)
            icon.toolTip = strings[.turnKnob]
            let label = page.label(strings[i == 0 ? .turnLeft : .turnRight], x + 40, page.y + row / 2, 58, weight: .medium)
            let start = stackTurns ? first : x + turnInset
            label.frame.size.width = start - x - 36
            mappingButton(page, control, long: false, x: start, w: x + width - start - 6)
            if isTesting { trialRow(page, control, x: x + 2, w: width - 4) }
        }
        page.y += row + 2
    }

    private func mappingButton(_ page: PanelCanvas, _ key: InputControl, long: Bool, x: CGFloat, w: CGFloat) {
        let slot = MappingSlot(control: key, long: long)
        let action = slot.action(in: config)
        let title = action.map { actionName($0, long: long) } ?? strings[.configure]
        let center = page.y + PanelCanvas.row / 2
        if isTesting {
            page.label(title, x + 8, center, w - 12, color: action == nil ? .secondaryLabelColor : .labelColor)
            return
        }
        let button = MappingButton(title) { [weak self] sender in
            self?.showActions(for: slot, at: sender)
        }
        page.add(button, x, center - 16, w - 2, 32)
        button.identifier = .init((long ? "vibekey.long." : "") + key.rawValue)
        button.isBordered = false
        button.isUnassigned = action == nil
        button.toolTip = slot.title(strings) + " · " + title
        button.setAccessibilityLabel(button.toolTip)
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
        field.bezelStyle = .roundedBezel
        field.setAccessibilityLabel(strings[command ? .shellAction : .recordAction])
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
        page.surface(command ? 54 : 98)
        page.y += 12
        if !command {
            page.add(recorder, 28, page.y, page.width - 56, 32)
            page.y += 44
        }
        page.add(field, 28, page.y, page.width - 56, 30)
        page.y += 52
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
