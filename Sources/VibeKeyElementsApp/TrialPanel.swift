import AppKit
import VibeKeyCore

extension SettingsViewController {
    static let testKeys: [UInt16: InputControl] = [
        18: .topButton, 19: .middleButton, 20: .bottomButton,
        49: .knobPress, 123: .knobLeft, 124: .knobRight
    ]

    func showPressHelp() {
        let page = PanelCanvas(frame: canvasFrame)
        backHeader(page, title: strings[.mappingHeaderLongPress])
        page.y += 16
        page.message(strings[.pressHelp], inset: 20)
        page.y += 32
        page.button(strings[.confirmOK], page.width - 142, page.y, 122) { [weak self] _ in self?.showHome() }
        page.y += 24
        present(page, screen: .editor)
    }

    func trialRow(_ page: PanelCanvas, _ key: InputControl, x: CGFloat, w: CGFloat) {
        let button = page.button("", x, page.y + PanelCanvas.row / 2, w) { [weak self] _ in
            self?.tryPress(key, .down)
            self?.tryPress(key, .up)
        }
        button.isBordered = false
        button.frame.size.height = PanelCanvas.row - 4
        button.frame.origin.y = page.y + 2
        button.identifier = .init("trial." + key.rawValue)
        button.setAccessibilityLabel(key.displayName(in: strings.language))
        button.onPress = { [weak self] in self?.tryPress(key, $0) }
    }

    func tryPress(_ key: InputControl, _ phase: ButtonPhase) {
        guard isTesting else { return }
        trialDispatcher.handle(control: key, phase: phase, configuration: config)
    }

    func displayTest(_ trigger: VibeKeyInputTrigger) {
        guard isTesting else { return }
        let slot: MappingSlot
        let result: String
        switch trigger {
        case let .shortPress(control, action):
            slot = MappingSlot(control: control, long: false)
            result = actionName(action, long: false)
        case let .longPressTap(control, action), let .longPressHoldBegin(control, action):
            slot = MappingSlot(control: control, long: true)
            result = actionName(action, long: true)
        case let .longPressHoldEnd(control, action):
            slot = MappingSlot(control: control, long: true)
            result = strings[.testRelease] + " " + actionName(action, long: false)
        }
        if let page = trialLabel?.superview {
            for button in page.subviews.compactMap({ $0 as? PanelButton }) where button.onPress != nil {
                button.wantsLayer = true
                button.layer?.cornerRadius = 8
                button.layer?.backgroundColor = button.identifier?.rawValue == "trial." + slot.control.rawValue
                    ? NSColor.controlAccentColor.withAlphaComponent(0.11).cgColor : nil
            }
        }
        let text = slot.title(strings) + " → " + result
        trialMessage = text
        trialLabel?.stringValue = text
        trialLabel?.toolTip = text
        trialLabel?.lineBreakMode = .byWordWrapping
    }
}
