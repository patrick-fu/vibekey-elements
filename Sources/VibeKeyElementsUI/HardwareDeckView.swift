import AppKit
import VibeKeyCore

final class HardwareDeckView: NSView {
    override var isFlipped: Bool { true }

    static let stageHeight: CGFloat = 164
    static let barHeight: CGFloat = 40
    static let totalHeight: CGFloat = stageHeight + barHeight

    var onSelectControl: ((InputControl) -> Void)?
    var onSimulatePress: ((InputControl, ButtonPhase) -> Void)?
    var onToggleTesting: (() -> Void)?

    private let card = SurfaceCardView()
    private let connectorCanvas = ConnectorLinesView()
    private let chassis = AU05ChassisView()
    private var tiles: [InputControl: ControlTileView] = [:]
    private let barDivider = HairlineDivider()
    private let liveDot = StatusDotView()
    private let readoutLabel = DS.makeLabel("", size: 11.5, weight: .regular, color: .secondaryLabelColor, tabular: true)
    private let testButton: PillButton

    private var config = VibeKeyConfiguration()
    private var snapshot = VibeKeyDeviceInfoSnapshot()
    private var strings: VibeKeyStrings = .current
    private var isDeviceAvailable = false
    private var selectedControl: InputControl = .topButton
    private var isTesting = false
    private var canTest = false
    private var pressedControls: Set<InputControl> = []
    private var activeFlashControl: InputControl?
    private var lastReadout: String?
    private var lastReadoutIsLive = false

    override init(frame frameRect: NSRect) {
        self.testButton = PillButton(title: "", symbol: "hand.tap", style: .accentPill) { _ in }
        super.init(frame: frameRect)
        addSubview(card)
        card.addSubview(connectorCanvas)
        card.addSubview(chassis)

        for control in InputControl.allCases {
            let tile = ControlTileView(control: control)
            tile.identifier = NSUserInterfaceItemIdentifier("vk.tile.\(control.rawValue)")
            tile.onSelect = { [weak self] ctrl in
                self?.onSelectControl?(ctrl)
            }
            card.addSubview(tile)
            tiles[control] = tile
        }

        chassis.identifier = NSUserInterfaceItemIdentifier("vk.chassis")
        chassis.onSelectControl = { [weak self] ctrl in
            self?.onSelectControl?(ctrl)
        }
        chassis.onSimulatePress = { [weak self] ctrl, phase in
            self?.onSimulatePress?(ctrl, phase)
        }

        card.addSubview(barDivider)
        card.addSubview(liveDot)
        readoutLabel.identifier = NSUserInterfaceItemIdentifier("vk.liveReadout")
        card.addSubview(readoutLabel)

        testButton.identifier = NSUserInterfaceItemIdentifier("vk.testToggle")
        testButton.cornerRadius = 6.5
        testButton.onClick = { [weak self] _ in
            self?.onToggleTesting?()
        }
        card.addSubview(testButton)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(
        config: VibeKeyConfiguration,
        snapshot: VibeKeyDeviceInfoSnapshot,
        isAvailable: Bool,
        strings: VibeKeyStrings,
        selectedControl: InputControl,
        isTesting: Bool,
        canTest: Bool,
        testDisabledReason: String?
    ) {
        self.config = config
        self.snapshot = snapshot
        self.isDeviceAvailable = isAvailable
        self.strings = strings
        self.selectedControl = selectedControl
        self.isTesting = isTesting
        self.canTest = canTest

        chassis.configure(
            selectedControl: selectedControl,
            isAvailable: isAvailable,
            isTesting: isTesting,
            micEnabled: snapshot.micEnabled,
            ledMode: config.ledMode,
            strings: strings
        )

        for control in InputControl.allCases {
            guard let tile = tiles[control] else { continue }
            let shortText = DS.actionName(config.action(for: control), long: false, strings: strings)
            let longText = config.longPressAction(for: control).map { DS.actionName($0, long: true, strings: strings) }
            tile.configure(
                shortAction: shortText,
                longAction: longText,
                isSelected: control == selectedControl,
                isHighlighted: pressedControls.contains(control) || activeFlashControl == control,
                strings: strings
            )
        }

        connectorCanvas.activeControl = activeFlashControl ?? selectedControl
        connectorCanvas.isFlashHighlight = activeFlashControl != nil

        testButton.title = strings[isTesting ? .endTest : .testInput]
        testButton.symbolName = isTesting ? "checkmark.circle.fill" : "hand.tap"
        testButton.isToggledOn = isTesting
        testButton.isEnabled = isTesting || canTest
        testButton.toolTip = isTesting
            ? strings[.endTest]
            : (canTest ? strings[.deckTestHint] : (testDisabledReason ?? strings[.hardwareUnavailableHint]))
        testButton.setAccessibilityLabel(testButton.title)

        updateReadoutDisplay()
        needsLayout = true
    }

    func setPressFeedback(
        pressed: Set<InputControl>,
        flashControl: InputControl?,
        knobTurnOffset: CGFloat,
        readout: String?,
        isLive: Bool
    ) {
        self.pressedControls = pressed
        self.activeFlashControl = flashControl
        self.lastReadout = readout
        self.lastReadoutIsLive = isLive

        chassis.setPressState(
            pressed: pressed,
            flashControl: flashControl,
            knobTurnOffset: knobTurnOffset
        )

        for control in InputControl.allCases {
            tiles[control]?.isHighlighted = pressed.contains(control) || flashControl == control
        }

        connectorCanvas.activeControl = flashControl ?? selectedControl
        connectorCanvas.isFlashHighlight = flashControl != nil || !pressed.isEmpty
        updateReadoutDisplay()
    }

    private func updateReadoutDisplay() {
        if let lastReadout, !lastReadout.isEmpty {
            readoutLabel.stringValue = lastReadout
            readoutLabel.textColor = lastReadoutIsLive ? DS.accentInk : .labelColor
            readoutLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: lastReadoutIsLive ? .medium : .regular)
            readoutLabel.toolTip = lastReadout
            liveDot.dotColor = lastReadoutIsLive ? DS.accentInk : .systemGreen
        } else if isTesting {
            let hint = strings[.deckTestHint]
            readoutLabel.stringValue = hint
            readoutLabel.textColor = DS.accentInk
            readoutLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
            readoutLabel.toolTip = strings[.testInstructions]
            liveDot.dotColor = DS.accentInk
        } else {
            let hint = strings[.deckIdleHint]
            readoutLabel.stringValue = hint
            readoutLabel.textColor = .secondaryLabelColor
            readoutLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .regular)
            readoutLabel.toolTip = hint
            liveDot.dotColor = isDeviceAvailable ? .systemGreen.withAlphaComponent(0.75) : .tertiaryLabelColor
        }
    }

    override func layout() {
        super.layout()
        card.frame = bounds

        let w = bounds.width
        let inset: CGFloat = 10
        let innerW = w - inset * 2
        let chassisW = min(138, max(112, round(innerW * 0.30)))
        let connectorGap: CGFloat = w < 420 ? 7 : 10
        let colW = max(96, floor((innerW - chassisW - connectorGap * 2) / 2))
        let chassisX = inset + colW + connectorGap
        let rightX = chassisX + chassisW + connectorGap

        let topY: CGFloat = 10
        let tileH: CGFloat = 44
        let tileGap: CGFloat = 6
        let chassisH: CGFloat = tileH * 3 + tileGap * 2 // 144

        chassis.frame = NSRect(x: chassisX, y: topY, width: chassisW, height: chassisH)

        let leftOrder: [InputControl] = [.topButton, .middleButton, .bottomButton]
        let rightOrder: [InputControl] = [.knobLeft, .knobPress, .knobRight]

        for (i, control) in leftOrder.enumerated() {
            let y = topY + CGFloat(i) * (tileH + tileGap)
            tiles[control]?.frame = NSRect(x: inset, y: y, width: colW, height: tileH)
        }
        for (i, control) in rightOrder.enumerated() {
            let y = topY + CGFloat(i) * (tileH + tileGap)
            tiles[control]?.frame = NSRect(x: rightX, y: y, width: w - inset - rightX, height: tileH)
        }

        connectorCanvas.frame = NSRect(x: 0, y: 0, width: w, height: Self.stageHeight)
        connectorCanvas.updateGeometry(
            leftTileMaxX: inset + colW,
            chassisMinX: chassisX,
            chassisMaxX: chassisX + chassisW,
            rightTileMinX: rightX,
            rowCenters: [topY + tileH / 2, topY + tileH + tileGap + tileH / 2, topY + (tileH + tileGap) * 2 + tileH / 2]
        )

        let barY = Self.stageHeight
        barDivider.frame = NSRect(x: 12, y: barY, width: w - 24, height: 1)

        let btnW = min(116, max(72, ceil(testButton.intrinsicContentSize.width)))
        let btnH: CGFloat = 24
        testButton.frame = NSRect(
            x: w - 12 - btnW,
            y: barY + round((Self.barHeight - btnH) / 2),
            width: btnW,
            height: btnH
        )

        liveDot.frame = NSRect(x: 14, y: barY + round((Self.barHeight - 6) / 2), width: 6, height: 6)
        let textX: CGFloat = 27
        let textW = max(60, testButton.frame.minX - textX - 10)
        let textH: CGFloat = 16
        readoutLabel.frame = NSRect(
            x: textX,
            y: barY + round((Self.barHeight - textH) / 2),
            width: textW,
            height: textH
        )
    }
}

private final class StatusDotView: NSView {
    var dotColor: NSColor = .tertiaryLabelColor { didSet { needsDisplay = true } }
    override func draw(_ dirtyRect: NSRect) {
        dotColor.setFill()
        NSBezierPath(ovalIn: bounds).fill()
    }
}

private final class ConnectorLinesView: NSView {
    override var isFlipped: Bool { true }

    var activeControl: InputControl = .topButton { didSet { needsDisplay = true } }
    var isFlashHighlight = false { didSet { needsDisplay = true } }

    private var leftTileMaxX: CGFloat = 0
    private var chassisMinX: CGFloat = 0
    private var chassisMaxX: CGFloat = 0
    private var rightTileMinX: CGFloat = 0
    private var rowCenters: [CGFloat] = []

    func updateGeometry(
        leftTileMaxX: CGFloat,
        chassisMinX: CGFloat,
        chassisMaxX: CGFloat,
        rightTileMinX: CGFloat,
        rowCenters: [CGFloat]
    ) {
        self.leftTileMaxX = leftTileMaxX
        self.chassisMinX = chassisMinX
        self.chassisMaxX = chassisMaxX
        self.rightTileMinX = rightTileMinX
        self.rowCenters = rowCenters
        needsDisplay = true
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        guard rowCenters.count == 3 else { return }
        let leftControls: [InputControl] = [.topButton, .middleButton, .bottomButton]
        let rightControls: [InputControl] = [.knobLeft, .knobPress, .knobRight]

        for (i, ctrl) in leftControls.enumerated() {
            let y = round(rowCenters[i]) + 0.5
            let active = ctrl == activeControl
            drawSegment(from: NSPoint(x: leftTileMaxX + 1, y: y), to: NSPoint(x: chassisMinX - 1, y: y), active: active)
        }
        for (i, ctrl) in rightControls.enumerated() {
            let y = round(rowCenters[i]) + 0.5
            let active = ctrl == activeControl
            drawSegment(from: NSPoint(x: chassisMaxX + 1, y: y), to: NSPoint(x: rightTileMinX - 1, y: y), active: active)
        }
    }

    private func drawSegment(from a: NSPoint, to b: NSPoint, active: Bool) {
        let path = NSBezierPath()
        path.move(to: a)
        path.line(to: b)
        if active {
            NSColor.controlAccentColor.withAlphaComponent(isFlashHighlight ? 0.95 : 0.72).setStroke()
            path.lineWidth = isFlashHighlight ? 1.8 : 1.4
        } else {
            DS.divider.setStroke()
            path.lineWidth = 1.0
        }
        path.stroke()
    }
}

private final class ControlTileView: NSView {
    override var isFlipped: Bool { true }

    let control: InputControl
    var onSelect: ((InputControl) -> Void)?

    var isSelected = false { didSet { needsDisplay = true } }
    var isHighlighted = false { didSet { needsDisplay = true } }

    private var shortAction: String = ""
    private var longAction: String?
    private var hovered = false
    private var tracking: NSTrackingArea?

    init(control: InputControl) {
        self.control = control
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(
        shortAction: String,
        longAction: String?,
        isSelected: Bool,
        isHighlighted: Bool,
        strings: VibeKeyStrings
    ) {
        self.shortAction = shortAction
        self.longAction = longAction
        self.isSelected = isSelected
        self.isHighlighted = isHighlighted

        let controlTitle = control.displayName(in: strings.language)
        if let longAction {
            toolTip = "\(controlTitle) · \(shortAction) / \(strings[.mappingHeaderLongPress]): \(longAction)"
        } else {
            toolTip = "\(controlTitle) · \(shortAction)"
        }
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel(toolTip ?? controlTitle)
        needsDisplay = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) { hovered = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hovered = false; needsDisplay = true }

    override func mouseDown(with event: NSEvent) {
        onSelect?(control)
    }

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.75, dy: 0.75)
        let path = NSBezierPath(roundedRect: rect, xRadius: DS.Radius.tile, yRadius: DS.Radius.tile)

        if isHighlighted {
            DS.accentPress.setFill()
            path.fill()
            NSColor.controlAccentColor.setStroke()
            path.lineWidth = 1.6
            path.stroke()
        } else if isSelected {
            DS.accentSoft.setFill()
            path.fill()
            NSColor.controlAccentColor.withAlphaComponent(0.75).setStroke()
            path.lineWidth = 1.4
            path.stroke()
        } else {
            (hovered ? DS.wellHover : DS.well).setFill()
            path.fill()
            DS.wellStroke.setStroke()
            path.lineWidth = 0.75
            path.stroke()
        }

        let isLeftColumn = control == .topButton || control == .middleButton || control == .bottomButton
        let badgeSize: CGFloat = 18
        let badgeX: CGFloat = 8
        let hasLong = longAction != nil

        // Leading micro-badge for instant hardware correspondence
        let badgeY: CGFloat = hasLong ? 7 : round((bounds.height - badgeSize) / 2)
        drawLeadingGlyph(in: NSRect(x: badgeX, y: badgeY, width: badgeSize, height: badgeSize), isKey: isLeftColumn)

        let textX = badgeX + badgeSize + 7
        let textW = max(20, bounds.width - textX - 8)
        let para = NSMutableParagraphStyle()
        para.lineBreakMode = .byTruncatingTail

        let primaryFont = NSFont.systemFont(ofSize: 12, weight: isSelected || isHighlighted ? .semibold : .medium)
        let primaryColor: NSColor = .labelColor
        let primaryStr = NSAttributedString(string: shortAction, attributes: [
            .font: primaryFont,
            .foregroundColor: primaryColor,
            .paragraphStyle: para
        ])
        let primaryH = ceil(primaryStr.size().height)

        if let longAction {
            primaryStr.draw(in: NSRect(x: textX, y: 7, width: textW, height: primaryH))

            // Subtle long-press dot + caption
            let dotRect = NSRect(x: textX, y: 29, width: 4.5, height: 4.5)
            DS.accentInk.withAlphaComponent(isSelected ? 0.92 : 0.65).setFill()
            NSBezierPath(ovalIn: dotRect).fill()

            let secFont = NSFont.systemFont(ofSize: 10.5, weight: .regular)
            let secStr = NSAttributedString(string: longAction, attributes: [
                .font: secFont,
                .foregroundColor: NSColor.secondaryLabelColor,
                .paragraphStyle: para
            ])
            let secH = ceil(secStr.size().height)
            secStr.draw(in: NSRect(x: textX + 8, y: round(31 - secH / 2), width: max(12, textW - 8), height: secH))
        } else {
            primaryStr.draw(in: NSRect(x: textX, y: round((bounds.height - primaryH) / 2), width: textW, height: primaryH))
        }
    }

    private func drawLeadingGlyph(in rect: NSRect, isKey: Bool) {
        if isKey {
            let orange = control == .topButton
            let pill = NSBezierPath(roundedRect: rect, xRadius: 4.5, yRadius: 4.5)
            if orange {
                NSGradient(starting: DS.keyOrangeTop, ending: DS.keyOrangeBottom)?.draw(in: pill, angle: 90)
            } else {
                NSGradient(starting: DS.keyIvoryTop, ending: DS.keyIvoryBottom)?.draw(in: pill, angle: 90)
                NSColor.black.withAlphaComponent(0.14).setStroke()
                pill.lineWidth = 0.6
                pill.stroke()
            }
            let attr: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 8.5, weight: .bold),
                .foregroundColor: orange ? DS.keyOrangeText : DS.keyIvoryText
            ]
            let s = NSAttributedString(string: control.displayLabel, attributes: attr)
            let sz = s.size()
            s.draw(at: NSPoint(x: round(rect.midX - sz.width / 2), y: round(rect.midY - sz.height / 2)))
            return
        }

        let symbolName: String
        switch control {
        case .knobLeft: symbolName = "arrow.counterclockwise"
        case .knobRight: symbolName = "arrow.clockwise"
        case .knobPress: symbolName = "circle.circle"
        default: symbolName = "circle"
        }

        if let img = DS.symbolImage(symbolName, pointSize: 11, weight: .semibold) {
            let color: NSColor = (isSelected || isHighlighted) ? DS.accentInk : .secondaryLabelColor
            let tinted = NSImage(size: img.size)
            tinted.lockFocus()
            let r = NSRect(origin: .zero, size: img.size)
            img.draw(in: r)
            color.set()
            r.fill(using: .sourceIn)
            tinted.unlockFocus()
            let scale = min(13 / max(1, img.size.width), 13 / max(1, img.size.height), 1.0)
            let w = img.size.width * scale
            let h = img.size.height * scale
            tinted.draw(in: NSRect(x: round(rect.midX - w / 2), y: round(rect.midY - h / 2), width: w, height: h))
        }
    }
}

final class AU05ChassisView: NSView {
    override var isFlipped: Bool { true }

    var onSelectControl: ((InputControl) -> Void)?
    var onSimulatePress: ((InputControl, ButtonPhase) -> Void)?

    private var selectedControl: InputControl = .topButton
    private var isAvailable = false
    private var isTesting = false
    private var micEnabled: Bool?
    private var ledMode: LEDMode = .auto
    private var strings: VibeKeyStrings = .current
    private var pressedControls: Set<InputControl> = []
    private var flashControl: InputControl?
    private var knobTurnOffset: CGFloat = 0
    private var hoveredControl: InputControl?
    private var mouseDownControl: InputControl?
    private var tracking: NSTrackingArea?

    func configure(
        selectedControl: InputControl,
        isAvailable: Bool,
        isTesting: Bool,
        micEnabled: Bool?,
        ledMode: LEDMode,
        strings: VibeKeyStrings
    ) {
        self.selectedControl = selectedControl
        self.isAvailable = isAvailable
        self.isTesting = isTesting
        self.micEnabled = micEnabled
        self.ledMode = ledMode
        self.strings = strings
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityLabel(strings[.deviceName])
        needsDisplay = true
    }

    func setPressState(pressed: Set<InputControl>, flashControl: InputControl?, knobTurnOffset: CGFloat) {
        self.pressedControls = pressed
        self.flashControl = flashControl
        self.knobTurnOffset = knobTurnOffset
        needsDisplay = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        tracking = area
    }

    override func mouseMoved(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        let hit = control(at: pt)
        if hit != hoveredControl {
            hoveredControl = hit
            toolTip = hit?.displayName(in: strings.language)
            needsDisplay = true
        }
    }

    override func mouseExited(with event: NSEvent) {
        if hoveredControl != nil {
            hoveredControl = nil
            needsDisplay = true
        }
    }

    override func mouseDown(with event: NSEvent) {
        let pt = convert(event.locationInWindow, from: nil)
        guard let hit = control(at: pt) else { return }
        mouseDownControl = hit
        if isTesting {
            onSimulatePress?(hit, .down)
        } else {
            onSelectControl?(hit)
        }
    }

    override func mouseUp(with event: NSEvent) {
        guard let down = mouseDownControl else { return }
        mouseDownControl = nil
        if isTesting {
            onSimulatePress?(down, .up)
        }
    }

    // MARK: - Geometry

    private func keycapRect(for index: Int) -> NSRect {
        let keyW = round(bounds.width * 0.285)
        let keyH: CGFloat = 36
        let x: CGFloat = 11
        let centers: [CGFloat] = [22, 72, 122]
        return NSRect(x: x, y: round(centers[index] - keyH / 2), width: keyW, height: keyH)
    }

    private func dialCenter() -> NSPoint {
        let keyMaxX = keycapRect(for: 0).maxX
        let cx = round(keyMaxX + (bounds.width - keyMaxX) / 2)
        return NSPoint(x: cx, y: 69)
    }

    private func dialCapRadius() -> CGFloat {
        let keyMaxX = keycapRect(for: 0).maxX
        let availW = bounds.width - keyMaxX - 14
        return min(27, max(20, floor(availW * 0.37)))
    }

    private func control(at point: NSPoint) -> InputControl? {
        let keys: [InputControl] = [.topButton, .middleButton, .bottomButton]
        for (i, ctrl) in keys.enumerated() {
            if keycapRect(for: i).insetBy(dx: -3, dy: -3).contains(point) {
                return ctrl
            }
        }
        let center = dialCenter()
        let r = dialCapRadius()
        let dx = point.x - center.x
        let dy = point.y - center.y
        let dist = hypot(dx, dy)
        if dist <= r * 0.88 {
            return .knobPress
        }
        if dist <= r + 15 {
            return dy < 0 ? .knobLeft : .knobRight
        }
        return nil
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        let chassisRect = bounds.insetBy(dx: 0.75, dy: 0.75)
        let chassisPath = NSBezierPath(roundedRect: chassisRect, xRadius: DS.Radius.chassis, yRadius: DS.Radius.chassis)

        NSGradient(starting: DS.chassisTop, ending: DS.chassisBottom)?.draw(in: chassisPath, angle: 90)

        // Crisp machined inner bevel rim
        NSColor.white.withAlphaComponent(0.13).setStroke()
        chassisPath.lineWidth = 0.85
        chassisPath.stroke()

        let innerBevel = NSBezierPath(roundedRect: chassisRect.insetBy(dx: 2, dy: 2), xRadius: DS.Radius.chassis - 2, yRadius: DS.Radius.chassis - 2)
        NSColor.black.withAlphaComponent(0.35).setStroke()
        innerBevel.lineWidth = 0.75
        innerBevel.stroke()

        drawLEDIndicator()
        drawKeycaps()
        drawRotaryKnob()
        drawMicGrille()
    }

    private func drawLEDIndicator() {
        let dotRect = NSRect(x: bounds.maxX - 13, y: 9, width: 4.5, height: 4.5)
        let dot = NSBezierPath(ovalIn: dotRect)

        let color: NSColor
        if !isAvailable || ledMode == .off {
            color = NSColor.white.withAlphaComponent(0.14)
        } else {
            switch ledMode {
            case .auto, .solid:
                color = NSColor(calibratedRed: 1.0, green: 0.84, blue: 0.56, alpha: 0.92)
            case .breathing:
                color = NSColor(calibratedRed: 0.42, green: 0.78, blue: 1.0, alpha: 0.95)
            case .off:
                color = NSColor.white.withAlphaComponent(0.14)
            }
        }
        color.setFill()
        dot.fill()
    }

    private func drawKeycaps() {
        let keys: [InputControl] = [.topButton, .middleButton, .bottomButton]
        for (i, ctrl) in keys.enumerated() {
            let rect = keycapRect(for: i)
            let isSelected = selectedControl == ctrl
            let isPressed = pressedControls.contains(ctrl) || flashControl == ctrl
            let isHovered = hoveredControl == ctrl
            let isOrange = ctrl == .topButton

            // Keycap socket recess
            let socket = NSBezierPath(roundedRect: rect.insetBy(dx: -2, dy: -2), xRadius: DS.Radius.keycap + 1.5, yRadius: DS.Radius.keycap + 1.5)
            NSColor.black.withAlphaComponent(0.55).setFill()
            socket.fill()

            // Selection / hover halo around socket
            if isSelected || isPressed {
                let halo = NSBezierPath(roundedRect: rect.insetBy(dx: -2.2, dy: -2.2), xRadius: DS.Radius.keycap + 2, yRadius: DS.Radius.keycap + 2)
                NSColor.controlAccentColor.withAlphaComponent(isPressed ? 1.0 : 0.85).setStroke()
                halo.lineWidth = isPressed ? 2.0 : 1.5
                halo.stroke()
            } else if isHovered {
                let halo = NSBezierPath(roundedRect: rect.insetBy(dx: -1.8, dy: -1.8), xRadius: DS.Radius.keycap + 1.8, yRadius: DS.Radius.keycap + 1.8)
                NSColor.white.withAlphaComponent(0.32).setStroke()
                halo.lineWidth = 1.0
                halo.stroke()
            }

            let pressOffset: CGFloat = isPressed ? 1.5 : 0
            let bodyRect = rect.offsetBy(dx: 0, dy: pressOffset)
            let body = NSBezierPath(roundedRect: bodyRect, xRadius: DS.Radius.keycap, yRadius: DS.Radius.keycap)
            (isOrange ? DS.keyOrangeLip : DS.keyIvoryLip).setFill()
            body.fill()

            let faceInsetBottom: CGFloat = isPressed ? 1.2 : 2.8
            let faceRect = NSRect(
                x: bodyRect.minX + 0.5,
                y: bodyRect.minY + 0.5,
                width: bodyRect.width - 1,
                height: bodyRect.height - faceInsetBottom
            )
            let face = NSBezierPath(roundedRect: faceRect, xRadius: DS.Radius.keycap - 0.5, yRadius: DS.Radius.keycap - 0.5)
            NSGradient(
                starting: isOrange ? DS.keyOrangeTop : DS.keyIvoryTop,
                ending: isOrange ? DS.keyOrangeBottom : DS.keyIvoryBottom
            )?.draw(in: face, angle: 90)

            // Crisp top specular edge
            NSColor.white.withAlphaComponent(isOrange ? 0.25 : 0.55).setStroke()
            face.lineWidth = 0.65
            face.stroke()

            let legendColor = isOrange ? DS.keyOrangeText : DS.keyIvoryText
            let legend = NSAttributedString(string: ctrl.displayLabel, attributes: [
                .font: NSFont.monospacedSystemFont(ofSize: 10.5, weight: .bold),
                .foregroundColor: legendColor.withAlphaComponent(isAvailable ? 0.92 : 0.72)
            ])
            let sz = legend.size()
            legend.draw(at: NSPoint(
                x: round(faceRect.midX - sz.width / 2),
                y: round(faceRect.midY - sz.height / 2)
            ))
        }
    }

    private func drawRotaryKnob() {
        let center = dialCenter()
        let r = dialCapRadius()
        let tickOuter = r + 7.5
        let tickInner = r + 3.5

        // Radial tick ring matching AU05 hardware
        for i in 0..<16 {
            let angle = CGFloat(i) * (2 * .pi / 16)
            let isMajor = i % 4 == 0
            let p1 = NSPoint(x: center.x + cos(angle) * (tickInner + (isMajor ? 0 : 1)), y: center.y + sin(angle) * (tickInner + (isMajor ? 0 : 1)))
            let p2 = NSPoint(x: center.x + cos(angle) * tickOuter, y: center.y + sin(angle) * tickOuter)
            let tick = NSBezierPath()
            tick.move(to: p1)
            tick.line(to: p2)
            tick.lineWidth = isMajor ? 1.1 : 0.7
            tick.lineCapStyle = .round
            NSColor.white.withAlphaComponent(isMajor ? 0.48 : 0.22).setStroke()
            tick.stroke()
        }

        // Upper/lower directional arc highlights for knobLeft (upper) & knobRight (lower)
        drawTurnArc(
            center: center,
            radius: r + 9.5,
            startDegrees: -145,
            endDegrees: -35,
            active: selectedControl == .knobLeft || flashControl == .knobLeft || pressedControls.contains(.knobLeft),
            hovered: hoveredControl == .knobLeft
        )
        drawTurnArc(
            center: center,
            radius: r + 9.5,
            startDegrees: 35,
            endDegrees: 145,
            active: selectedControl == .knobRight || flashControl == .knobRight || pressedControls.contains(.knobRight),
            hovered: hoveredControl == .knobRight
        )

        let pressActive = pressedControls.contains(.knobPress) || flashControl == .knobPress
        let pressSelected = selectedControl == .knobPress
        let pressHovered = hoveredControl == .knobPress

        // Knurled dark metallic skirt
        let skirtRect = NSRect(x: center.x - r - 2, y: center.y - r - 1.5, width: (r + 2) * 2, height: (r + 2) * 2)
        let skirt = NSBezierPath(ovalIn: skirtRect)
        NSColor.black.withAlphaComponent(0.65).setFill()
        skirt.fill()

        if pressSelected || pressActive {
            let ring = NSBezierPath(ovalIn: skirtRect.insetBy(dx: -1.5, dy: -1.5))
            NSColor.controlAccentColor.withAlphaComponent(pressActive ? 1.0 : 0.85).setStroke()
            ring.lineWidth = pressActive ? 2.0 : 1.5
            ring.stroke()
        } else if pressHovered {
            let ring = NSBezierPath(ovalIn: skirtRect.insetBy(dx: -1.2, dy: -1.2))
            NSColor.white.withAlphaComponent(0.32).setStroke()
            ring.lineWidth = 1.0
            ring.stroke()
        }

        // Brushed aluminum top dial face
        let capR = pressActive ? r - 1.0 : r
        let capRect = NSRect(x: center.x - capR, y: center.y - capR + (pressActive ? 1.0 : 0), width: capR * 2, height: capR * 2)
        let cap = NSBezierPath(ovalIn: capRect)
        let lightMetal = NSColor(calibratedWhite: pressActive ? 0.84 : 0.93, alpha: 1)
        let midMetal = NSColor(calibratedWhite: pressActive ? 0.62 : 0.72, alpha: 1)
        let darkMetal = NSColor(calibratedWhite: pressActive ? 0.44 : 0.52, alpha: 1)
        NSGradient(colors: [lightMetal, midMetal, lightMetal.blended(withFraction: 0.25, of: darkMetal) ?? midMetal, darkMetal])?
            .draw(in: cap, angle: 42)

        NSColor.white.withAlphaComponent(0.45).setStroke()
        cap.lineWidth = 0.75
        cap.stroke()

        // Inner machined chamfer circle
        let innerChamfer = NSBezierPath(ovalIn: capRect.insetBy(dx: 2.5, dy: 2.5))
        NSColor.black.withAlphaComponent(0.10).setStroke()
        innerChamfer.lineWidth = 0.6
        innerChamfer.stroke()

        // Machined indicator notch (rotates on left/right turns)
        let baseAngle: CGFloat = -.pi / 4
        let currentAngle = baseAngle + knobTurnOffset
        let notch = NSBezierPath()
        let cx = capRect.midX
        let cy = capRect.midY
        notch.move(to: NSPoint(x: cx + cos(currentAngle) * capR * 0.42, y: cy + sin(currentAngle) * capR * 0.42))
        notch.line(to: NSPoint(x: cx + cos(currentAngle) * capR * 0.78, y: cy + sin(currentAngle) * capR * 0.78))
        notch.lineWidth = 2.4
        notch.lineCapStyle = .round
        NSColor(calibratedWhite: 0.14, alpha: 0.88).setStroke()
        notch.stroke()
    }

    private func drawTurnArc(
        center: NSPoint,
        radius: CGFloat,
        startDegrees: CGFloat,
        endDegrees: CGFloat,
        active: Bool,
        hovered: Bool
    ) {
        guard active || hovered else { return }
        let arc = NSBezierPath()
        arc.appendArc(withCenter: center, radius: radius, startAngle: startDegrees, endAngle: endDegrees, clockwise: false)
        arc.lineCapStyle = .round
        arc.lineWidth = active ? 2.0 : 1.3
        (active ? NSColor.controlAccentColor : NSColor.white.withAlphaComponent(0.42)).setStroke()
        arc.stroke()
    }

    private func drawMicGrille() {
        let center = dialCenter()
        let grilleY = bounds.maxY - 17
        let cols = 7
        let spacing: CGFloat = 4.5
        let startX = center.x - CGFloat(cols - 1) * spacing / 2
        let activeColor: NSColor
        if isAvailable, micEnabled == true {
            activeColor = NSColor.systemGreen.withAlphaComponent(0.65)
        } else {
            activeColor = NSColor.white.withAlphaComponent(0.18)
        }
        activeColor.setFill()
        for row in 0..<2 {
            for col in 0..<cols {
                let x = startX + CGFloat(col) * spacing
                let y = grilleY + CGFloat(row) * 4.2
                NSBezierPath(ovalIn: NSRect(x: x - 0.9, y: y - 0.9, width: 1.8, height: 1.8)).fill()
            }
        }
    }
}
