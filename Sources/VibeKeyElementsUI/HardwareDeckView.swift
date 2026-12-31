import AppKit
import VibeKeyCore

final class HardwareDeckView: NSView {
    override var isFlipped: Bool { true }

    static let stageHeight: CGFloat = 256
    static let barHeight: CGFloat = 38
    static let totalHeight: CGFloat = stageHeight + barHeight

    var onSelectControl: ((InputControl) -> Void)?
    var onSimulatePress: ((InputControl, ButtonPhase) -> Void)?
    var onToggleTesting: (() -> Void)?

    private let card = SurfaceCardView()
    private let connectorCanvas = VerticalLeaderLinesView()
    private let hardwareStage = AU05VerticalHardwareView()
    private var tiles: [InputControl: ControlRowTileView] = [:]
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
        card.addSubview(hardwareStage)
        card.addSubview(connectorCanvas)

        for control in InputControl.allCases {
            let isCompactTurn = (control == .knobLeft || control == .knobRight)
            let tile = ControlRowTileView(control: control, compactTurn: isCompactTurn)
            tile.identifier = NSUserInterfaceItemIdentifier("vk.tile.\(control.rawValue)")
            tile.onSelect = { [weak self] ctrl in
                self?.onSelectControl?(ctrl)
            }
            card.addSubview(tile)
            tiles[control] = tile
        }

        hardwareStage.identifier = NSUserInterfaceItemIdentifier("vk.chassis")
        hardwareStage.onSelectControl = { [weak self] ctrl in
            self?.onSelectControl?(ctrl)
        }
        hardwareStage.onSimulatePress = { [weak self] ctrl, phase in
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

        hardwareStage.configure(
            selectedControl: selectedControl,
            isAvailable: isAvailable,
            isTesting: isTesting && canTest,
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

        hardwareStage.setPressState(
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
        } else if isTesting && canTest {
            let hint = strings[.deckTestHint]
            readoutLabel.stringValue = hint
            readoutLabel.textColor = DS.accentInk
            readoutLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
            readoutLabel.toolTip = strings[.testInstructions]
            liveDot.dotColor = DS.accentInk
        } else if canTest {
            let hint = strings[.deckIdleHint]
            readoutLabel.stringValue = hint
            readoutLabel.textColor = .secondaryLabelColor
            readoutLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .regular)
            readoutLabel.toolTip = hint
            liveDot.dotColor = .systemGreen.withAlphaComponent(0.75)
        } else {
            let hint = strings[.deckOfflineHint]
            readoutLabel.stringValue = hint
            readoutLabel.textColor = .secondaryLabelColor
            readoutLabel.font = NSFont.systemFont(ofSize: 11.5, weight: .regular)
            readoutLabel.toolTip = hint
            liveDot.dotColor = isDeviceAvailable ? .systemOrange.withAlphaComponent(0.85) : .tertiaryLabelColor
        }
    }

    override func layout() {
        super.layout()
        card.frame = bounds

        let w = bounds.width
        let inset: CGFloat = 10
        let pedestalW: CGFloat = w < 420 ? 94 : 108
        let pedestalH: CGFloat = Self.stageHeight - inset * 2 // 236
        hardwareStage.frame = NSRect(x: inset, y: inset, width: pedestalW, height: pedestalH)

        let leaderGap: CGFloat = w < 420 ? 12 : 16
        let cardsX = inset + pedestalW + leaderGap
        let cardsW = max(160, w - inset - cardsX)

        // Compute exact photo geometry inside hardwareStage (converted to deck card coords)
        let photoLocal = hardwareStage.photoDrawRect(for: hardwareStage.bounds)
        let photoInCard = NSRect(
            x: hardwareStage.frame.minX + photoLocal.minX,
            y: hardwareStage.frame.minY + photoLocal.minY,
            width: photoLocal.width,
            height: photoLocal.height
        )

        let dialCenterY = photoInCard.minY + photoInCard.height * AU05LayoutRatios.dialCenterY
        let k1CenterY = photoInCard.minY + photoInCard.height * AU05LayoutRatios.k1CenterY
        let k2CenterY = photoInCard.minY + photoInCard.height * AU05LayoutRatios.k2CenterY
        let k3CenterY = photoInCard.minY + photoInCard.height * AU05LayoutRatios.k3CenterY

        let rowH: CGFloat = 34
        let turnRowH: CGFloat = 33
        let turnGap: CGFloat = 6

        // Align K1, K2, K3 cards dead-center to physical keycaps on the official AU05 photo
        tiles[.topButton]?.frame = NSRect(x: cardsX, y: round(k1CenterY - rowH / 2), width: cardsW, height: rowH)
        tiles[.middleButton]?.frame = NSRect(x: cardsX, y: round(k2CenterY - rowH / 2), width: cardsW, height: rowH)
        tiles[.bottomButton]?.frame = NSRect(x: cardsX, y: round(k3CenterY - rowH / 2), width: cardsW, height: rowH)

        // Align Dial Press dead-center with the physical Dial, and place Turn Left / Turn Right cleanly above
        let pressY = round(dialCenterY - rowH / 2)
        tiles[.knobPress]?.frame = NSRect(x: cardsX, y: pressY, width: cardsW, height: rowH)

        let turnY = max(inset + 6, pressY - turnRowH - 5)
        let halfW = floor((cardsW - turnGap) / 2)
        tiles[.knobLeft]?.frame = NSRect(x: cardsX, y: turnY, width: halfW, height: turnRowH)
        tiles[.knobRight]?.frame = NSRect(x: cardsX + halfW + turnGap, y: turnY, width: cardsW - halfW - turnGap, height: turnRowH)

        // Leader lines from physical AU05 edges to the aligned right-hand cards
        let dialRightX = photoInCard.minX + photoInCard.width * (AU05LayoutRatios.dialCenterX + AU05LayoutRatios.dialRadiusX) + 4
        let keyRightX = photoInCard.minX + photoInCard.width * (AU05LayoutRatios.keyMinX + AU05LayoutRatios.keyWidth) + 4

        connectorCanvas.frame = NSRect(x: 0, y: 0, width: w, height: Self.stageHeight)
        connectorCanvas.updateGeometry(
            pedestalMaxX: hardwareStage.frame.maxX,
            cardsMinX: cardsX,
            dialAnchor: NSPoint(x: dialRightX, y: dialCenterY),
            dialUpperAnchor: NSPoint(x: dialRightX - 3, y: dialCenterY - 14),
            turnRowMidY: turnY + turnRowH / 2,
            pressRowMidY: pressY + rowH / 2,
            keyRightX: keyRightX,
            keyCenters: [k1CenterY, k2CenterY, k3CenterY]
        )

        // Bottom Live Telemetry & Safe Test Bar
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

/// Measured normalized geometry of the real Ulanzi AU05 Moonlight Silver top-down photo (436×1609).
enum AU05LayoutRatios {
    static let dialCenterX: CGFloat = 0.496
    static let dialCenterY: CGFloat = 0.306
    static let dialRadiusX: CGFloat = 0.426

    static let keyMinX: CGFloat = 0.204
    static let keyWidth: CGFloat = 0.588
    static let keyHeight: CGFloat = 0.157

    static let k1MinY: CGFloat = 0.454
    static let k2MinY: CGFloat = 0.620
    static let k3MinY: CGFloat = 0.786

    static let k1CenterY: CGFloat = k1MinY + keyHeight / 2
    static let k2CenterY: CGFloat = k2MinY + keyHeight / 2
    static let k3CenterY: CGFloat = k3MinY + keyHeight / 2
}

private final class StatusDotView: NSView {
    var dotColor: NSColor = .tertiaryLabelColor { didSet { needsDisplay = true } }
    override func draw(_ dirtyRect: NSRect) {
        dotColor.setFill()
        NSBezierPath(ovalIn: bounds).fill()
    }
}

private final class VerticalLeaderLinesView: NSView {
    override var isFlipped: Bool { true }

    var activeControl: InputControl = .topButton { didSet { needsDisplay = true } }
    var isFlashHighlight = false { didSet { needsDisplay = true } }

    private var pedestalMaxX: CGFloat = 0
    private var cardsMinX: CGFloat = 0
    private var dialAnchor: NSPoint = .zero
    private var dialUpperAnchor: NSPoint = .zero
    private var turnRowMidY: CGFloat = 0
    private var pressRowMidY: CGFloat = 0
    private var keyRightX: CGFloat = 0
    private var keyCenters: [CGFloat] = []

    func updateGeometry(
        pedestalMaxX: CGFloat,
        cardsMinX: CGFloat,
        dialAnchor: NSPoint,
        dialUpperAnchor: NSPoint,
        turnRowMidY: CGFloat,
        pressRowMidY: CGFloat,
        keyRightX: CGFloat,
        keyCenters: [CGFloat]
    ) {
        self.pedestalMaxX = pedestalMaxX
        self.cardsMinX = cardsMinX
        self.dialAnchor = dialAnchor
        self.dialUpperAnchor = dialUpperAnchor
        self.turnRowMidY = turnRowMidY
        self.pressRowMidY = pressRowMidY
        self.keyRightX = keyRightX
        self.keyCenters = keyCenters
        needsDisplay = true
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        guard keyCenters.count == 3 else { return }

        // 1. Dial Turn elbow connector (active for knobLeft or knobRight)
        let turnActive = activeControl == .knobLeft || activeControl == .knobRight
        drawTurnElbow(active: turnActive)

        // 2. Dial Press horizontal connector
        drawStraightLeader(
            fromX: dialAnchor.x,
            toX: cardsMinX - 2,
            y: round(pressRowMidY) + 0.5,
            active: activeControl == .knobPress
        )

        // 3. K1, K2, K3 horizontal connectors aligned to physical keys
        let keyControls: [InputControl] = [.topButton, .middleButton, .bottomButton]
        for (i, ctrl) in keyControls.enumerated() {
            drawStraightLeader(
                fromX: keyRightX,
                toX: cardsMinX - 2,
                y: round(keyCenters[i]) + 0.5,
                active: activeControl == ctrl
            )
        }
    }

    private func drawTurnElbow(active: Bool) {
        let elbowX = round((pedestalMaxX + cardsMinX) / 2) + 0.5
        let targetY = round(turnRowMidY) + 0.5
        let startY = round(dialUpperAnchor.y) + 0.5

        let path = NSBezierPath()
        path.move(to: NSPoint(x: dialUpperAnchor.x, y: startY))
        path.line(to: NSPoint(x: elbowX, y: startY))
        path.line(to: NSPoint(x: elbowX, y: targetY))
        path.line(to: NSPoint(x: cardsMinX - 2, y: targetY))
        path.lineJoinStyle = .round

        if active {
            DS.accentInk.withAlphaComponent(isFlashHighlight ? 1.0 : 0.85).setStroke()
            path.lineWidth = isFlashHighlight ? 1.8 : 1.4
            path.stroke()

            let dot = NSBezierPath(ovalIn: NSRect(x: dialUpperAnchor.x - 2, y: startY - 2, width: 4, height: 4))
            DS.accentInk.setFill()
            dot.fill()
        } else {
            DS.divider.setStroke()
            path.lineWidth = 1.0
            path.stroke()
        }
    }

    private func drawStraightLeader(fromX: CGFloat, toX: CGFloat, y: CGFloat, active: Bool) {
        let path = NSBezierPath()
        path.move(to: NSPoint(x: fromX, y: y))
        path.line(to: NSPoint(x: toX, y: y))

        if active {
            DS.accentInk.withAlphaComponent(isFlashHighlight ? 1.0 : 0.85).setStroke()
            path.lineWidth = isFlashHighlight ? 1.8 : 1.4
            path.stroke()

            let dot = NSBezierPath(ovalIn: NSRect(x: fromX - 2, y: y - 2, width: 4, height: 4))
            DS.accentInk.setFill()
            dot.fill()
        } else {
            DS.divider.setStroke()
            path.lineWidth = 1.0
            path.stroke()
        }
    }
}

/// Interactive hardware stage rendering the real official AU05 Moonlight Silver transparent PNG
/// with pixel-aligned selection highlights, live press feedback, and directional dial turn arcs.
final class AU05VerticalHardwareView: NSView {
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

    func photoDrawRect(for rect: NSRect) -> NSRect {
        let verticalPad: CGFloat = 8
        let targetH = max(120, rect.height - verticalPad * 2)
        let targetW = round(targetH / AU05HardwareAsset.aspectRatioHeightOverWidth)
        let x = round((rect.width - targetW) / 2)
        let y = round((rect.height - targetH) / 2)
        return NSRect(x: x, y: y, width: targetW, height: targetH)
    }

    func keycapRect(for control: InputControl, in photo: NSRect) -> NSRect? {
        let minYRatio: CGFloat
        switch control {
        case .topButton: minYRatio = AU05LayoutRatios.k1MinY
        case .middleButton: minYRatio = AU05LayoutRatios.k2MinY
        case .bottomButton: minYRatio = AU05LayoutRatios.k3MinY
        default: return nil
        }
        return NSRect(
            x: photo.minX + photo.width * AU05LayoutRatios.keyMinX,
            y: photo.minY + photo.height * minYRatio,
            width: photo.width * AU05LayoutRatios.keyWidth,
            height: photo.height * AU05LayoutRatios.keyHeight
        )
    }

    func dialGeometry(in photo: NSRect) -> (center: NSPoint, radius: CGFloat) {
        let center = NSPoint(
            x: photo.minX + photo.width * AU05LayoutRatios.dialCenterX,
            y: photo.minY + photo.height * AU05LayoutRatios.dialCenterY
        )
        let radius = photo.width * AU05LayoutRatios.dialRadiusX
        return (center, radius)
    }

    /// Returns the local center point for a physical control inside this view (used by hit testing & verification).
    public func localCenter(for control: InputControl) -> NSPoint {
        let photo = photoDrawRect(for: bounds)
        if let kr = keycapRect(for: control, in: photo) {
            return NSPoint(x: kr.midX, y: kr.midY)
        }
        let (center, radius) = dialGeometry(in: photo)
        switch control {
        case .knobPress: return center
        case .knobLeft: return NSPoint(x: center.x - radius - 3, y: center.y)
        case .knobRight: return NSPoint(x: center.x + radius + 3, y: center.y)
        default: return center
        }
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

    private func control(at point: NSPoint) -> InputControl? {
        let photo = photoDrawRect(for: bounds)
        for ctrl in [InputControl.topButton, .middleButton, .bottomButton] {
            if let rect = keycapRect(for: ctrl, in: photo),
               rect.insetBy(dx: -4, dy: -2).contains(point) {
                return ctrl
            }
        }
        let (center, radius) = dialGeometry(in: photo)
        let dx = point.x - center.x
        let dy = point.y - center.y
        let dist = hypot(dx, dy)
        if dist <= radius * 0.78 {
            return .knobPress
        }
        if dist <= radius + 15 {
            return dx < 0 ? .knobLeft : .knobRight
        }
        return nil
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        let isDark = DS.isDark(effectiveAppearance)

        // 1. Quiet recessed hardware stage pedestal (gives Moonlight Silver crisp contrast in Light & Dark)
        let stageRect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let stagePath = NSBezierPath(roundedRect: stageRect, xRadius: DS.Radius.stage, yRadius: DS.Radius.stage)
        DS.stageWell.setFill()
        stagePath.fill()

        if isDark {
            // Subtle studio top spotlight on dark pedestal
            let grad = NSGradient(
                starting: NSColor.white.withAlphaComponent(0.055),
                ending: NSColor.clear
            )
            grad?.draw(in: stagePath, angle: 90)
        } else {
            // Subtle depth gradient on light pedestal
            let grad = NSGradient(
                starting: NSColor.white.withAlphaComponent(0.32),
                ending: NSColor.black.withAlphaComponent(0.03)
            )
            grad?.draw(in: stagePath, angle: 90)
        }

        DS.stageWellStroke.setStroke()
        stagePath.lineWidth = 0.75
        stagePath.stroke()

        let photoRect = photoDrawRect(for: bounds)

        // 2. Real official AU05 Moonlight Silver transparent studio PNG (with grounded drop shadow)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowBlurRadius = isDark ? 10 : 7
        shadow.shadowOffset = NSSize(width: 0, height: -2.5)
        shadow.shadowColor = NSColor.black.withAlphaComponent(isDark ? 0.58 : 0.22)
        shadow.set()

        let photoAlpha: CGFloat = isAvailable ? 1.0 : 0.78
        if let officialImage = AU05HardwareAsset.moonlightSilverImage() {
            NSGraphicsContext.current?.imageInterpolation = .high
            officialImage.draw(
                in: photoRect,
                from: .zero,
                operation: .sourceOver,
                fraction: photoAlpha,
                respectFlipped: true,
                hints: [.interpolation: NSImageInterpolation.high.rawValue]
            )
        } else {
            drawVerticalFallback(in: photoRect, alpha: photoAlpha)
        }
        NSGraphicsContext.restoreGraphicsState()

        // 3. Subtle mic live status dot near top slotted vents when online & mic enabled
        if isAvailable, micEnabled == true {
            let dotRect = NSRect(
                x: photoRect.maxX - 9,
                y: photoRect.minY + photoRect.height * 0.068,
                width: 4,
                height: 4
            )
            NSColor.systemGreen.withAlphaComponent(0.9).setFill()
            NSBezierPath(ovalIn: dotRect).fill()
        }

        // 4. Pixel-aligned interactive overlays on top of dial & 3 physical keys
        drawDialOverlay(in: photoRect)
        drawKeyOverlays(in: photoRect)
    }

    private func drawDialOverlay(in photo: NSRect) {
        let (center, radius) = dialGeometry(in: photo)
        let pressSelected = selectedControl == .knobPress
        let pressActive = pressedControls.contains(.knobPress) || flashControl == .knobPress
        let pressHovered = hoveredControl == .knobPress

        let leftSelected = selectedControl == .knobLeft
        let leftActive = pressedControls.contains(.knobLeft) || flashControl == .knobLeft || knobTurnOffset < -0.05
        let leftHovered = hoveredControl == .knobLeft

        let rightSelected = selectedControl == .knobRight
        let rightActive = pressedControls.contains(.knobRight) || flashControl == .knobRight || knobTurnOffset > 0.05
        let rightHovered = hoveredControl == .knobRight

        // Subtle press depression fill + crisp rim selection ring for knobPress
        if pressSelected || pressActive || pressHovered {
            let dialRect = NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
            let circle = NSBezierPath(ovalIn: dialRect)

            if pressActive {
                NSColor.controlAccentColor.withAlphaComponent(0.24).setFill()
                circle.fill()
            } else if pressSelected {
                NSColor.controlAccentColor.withAlphaComponent(0.11).setFill()
                circle.fill()
            }

            let ringColor: NSColor = (pressSelected || pressActive)
                ? DS.accentInk.withAlphaComponent(pressActive ? 1.0 : 0.92)
                : NSColor.labelColor.withAlphaComponent(0.32)
            ringColor.setStroke()
            circle.lineWidth = pressActive ? 2.2 : (pressSelected ? 1.8 : 1.1)
            circle.stroke()
        }

        // Curved directional turn arcs wrapping the left & right rim of the dial
        let arcRadius = radius + 4.5
        if leftSelected || leftActive || leftHovered {
            drawDirectionalArc(
                center: center,
                radius: arcRadius,
                isLeft: true,
                emphasized: leftSelected || leftActive,
                flashing: leftActive
            )
        }
        if rightSelected || rightActive || rightHovered {
            drawDirectionalArc(
                center: center,
                radius: arcRadius,
                isLeft: false,
                emphasized: rightSelected || rightActive,
                flashing: rightActive
            )
        }
    }

    private func drawDirectionalArc(
        center: NSPoint,
        radius: CGFloat,
        isLeft: Bool,
        emphasized: Bool,
        flashing: Bool
    ) {
        // In flipped coords: 0° = right, 90° = down, 180° = left, -90° (270°) = up
        let startDeg: CGFloat = isLeft ? 228 : -48
        let endDeg: CGFloat = isLeft ? 132 : 48
        let clockwise = isLeft // left arc sweeps counter-clockwise visually (up->left->down)

        let arc = NSBezierPath()
        arc.appendArc(withCenter: center, radius: radius, startAngle: startDeg, endAngle: endDeg, clockwise: clockwise)
        arc.lineCapStyle = .round
        arc.lineWidth = flashing ? 2.3 : (emphasized ? 1.8 : 1.2)
        let color: NSColor = emphasized
            ? DS.accentInk.withAlphaComponent(flashing ? 1.0 : 0.92)
            : NSColor.secondaryLabelColor.withAlphaComponent(0.55)
        color.setStroke()
        arc.stroke()

        // Precision arrowhead at the end of the directional arc
        let tipRad = endDeg * .pi / 180.0
        let tip = NSPoint(x: center.x + cos(tipRad) * radius, y: center.y + sin(tipRad) * radius)
        // Tangent direction along arc sweep
        let tangentAngle = tipRad + (isLeft ? -.pi / 2 : .pi / 2)
        let arrowLen: CGFloat = flashing ? 5.0 : 4.2
        let spread: CGFloat = 0.56

        let arrow = NSBezierPath()
        arrow.move(to: NSPoint(
            x: tip.x - cos(tangentAngle - spread) * arrowLen,
            y: tip.y - sin(tangentAngle - spread) * arrowLen
        ))
        arrow.line(to: tip)
        arrow.line(to: NSPoint(
            x: tip.x - cos(tangentAngle + spread) * arrowLen,
            y: tip.y - sin(tangentAngle + spread) * arrowLen
        ))
        arrow.lineWidth = flashing ? 2.0 : 1.6
        arrow.lineCapStyle = .round
        arrow.lineJoinStyle = .round
        color.setStroke()
        arrow.stroke()
    }

    private func drawKeyOverlays(in photo: NSRect) {
        for ctrl in [InputControl.topButton, .middleButton, .bottomButton] {
            guard let keyRect = keycapRect(for: ctrl, in: photo) else { continue }
            let isSelected = selectedControl == ctrl
            let isPressed = pressedControls.contains(ctrl) || flashControl == ctrl
            let isHovered = hoveredControl == ctrl
            guard isSelected || isPressed || isHovered else { continue }

            let path = NSBezierPath(roundedRect: keyRect, xRadius: 3.5, yRadius: 3.5)

            if isPressed {
                NSColor.controlAccentColor.withAlphaComponent(0.26).setFill()
                path.fill()
                // Subtle inner shadow to convey physical key depression
                let inset = NSBezierPath(roundedRect: keyRect.insetBy(dx: 1, dy: 1), xRadius: 2.8, yRadius: 2.8)
                NSColor.black.withAlphaComponent(0.14).setStroke()
                inset.lineWidth = 1.0
                inset.stroke()
            } else if isSelected {
                NSColor.controlAccentColor.withAlphaComponent(0.12).setFill()
                path.fill()
            } else if isHovered {
                NSColor.controlAccentColor.withAlphaComponent(0.06).setFill()
                path.fill()
            }

            let strokeColor: NSColor = (isSelected || isPressed)
                ? DS.accentInk.withAlphaComponent(isPressed ? 1.0 : 0.92)
                : NSColor.labelColor.withAlphaComponent(0.28)
            strokeColor.setStroke()
            path.lineWidth = isPressed ? 2.2 : (isSelected ? 1.8 : 1.0)
            path.stroke()
        }
    }

    /// Faithful slim vertical AU05 fallback renderer if the bundled PNG is unavailable.
    private func drawVerticalFallback(in photo: NSRect, alpha: CGFloat) {
        let body = NSBezierPath(roundedRect: photo, xRadius: 7, yRadius: 7)
        NSGradient(
            starting: DS.silverBodyTop.withAlphaComponent(alpha),
            ending: DS.silverBodyBottom.withAlphaComponent(alpha)
        )?.draw(in: body, angle: 90)
        NSColor.black.withAlphaComponent(0.16 * alpha).setStroke()
        body.lineWidth = 0.75
        body.stroke()

        // 6 vertical mic vents
        let ventW: CGFloat = 3.2
        let ventH = photo.height * 0.065
        let ventGap: CGFloat = 3.4
        let totalVentW = ventW * 6 + ventGap * 5
        let ventStartX = photo.midX - totalVentW / 2
        let ventY = photo.minY + photo.height * 0.088
        NSColor(calibratedWhite: 0.28, alpha: 0.7 * alpha).setFill()
        for i in 0..<6 {
            let vr = NSRect(x: ventStartX + CGFloat(i) * (ventW + ventGap), y: ventY, width: ventW, height: ventH)
            NSBezierPath(roundedRect: vr, xRadius: 1.5, yRadius: 1.5).fill()
        }

        // Dial with warm halo + 4 diagonal ticks
        let (center, radius) = dialGeometry(in: photo)
        let haloRect = NSRect(x: center.x - radius - 2, y: center.y - radius - 2, width: (radius + 2) * 2, height: (radius + 2) * 2)
        DS.warmHalo.withAlphaComponent(0.6 * alpha).setFill()
        NSBezierPath(ovalIn: haloRect).fill()

        let dialRect = NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        let dial = NSBezierPath(ovalIn: dialRect)
        NSGradient(starting: DS.silverBodyTop.withAlphaComponent(alpha), ending: DS.silverBodyBottom.withAlphaComponent(alpha))?
            .draw(in: dial, angle: 45)
        NSColor.black.withAlphaComponent(0.2 * alpha).setStroke()
        dial.lineWidth = 0.7
        dial.stroke()

        for deg in [45.0, 135.0, 225.0, 315.0] {
            let rad = CGFloat(deg * .pi / 180.0)
            let tick = NSBezierPath()
            tick.move(to: NSPoint(x: center.x + cos(rad) * radius * 0.65, y: center.y + sin(rad) * radius * 0.65))
            tick.line(to: NSPoint(x: center.x + cos(rad) * radius * 0.82, y: center.y + sin(rad) * radius * 0.82))
            tick.lineWidth = 1.0
            NSColor(calibratedWhite: 0.35, alpha: 0.8 * alpha).setStroke()
            tick.stroke()
        }

        // 3 vertical white keys with engraved icons
        for ctrl in [InputControl.topButton, .middleButton, .bottomButton] {
            guard let kr = keycapRect(for: ctrl, in: photo) else { continue }
            let well = NSBezierPath(roundedRect: kr.insetBy(dx: -1.5, dy: -1.5), xRadius: 3.5, yRadius: 3.5)
            DS.warmHalo.withAlphaComponent(0.75 * alpha).setFill()
            well.fill()

            let cap = NSBezierPath(roundedRect: kr, xRadius: 2.5, yRadius: 2.5)
            NSGradient(starting: DS.keyWhiteTop.withAlphaComponent(alpha), ending: DS.keyWhiteBottom.withAlphaComponent(alpha))?
                .draw(in: cap, angle: 90)
            NSColor.black.withAlphaComponent(0.14 * alpha).setStroke()
            cap.lineWidth = 0.6
            cap.stroke()

            DS.drawTintedSymbol(
                DS.hardwareSymbolName(for: ctrl),
                in: kr.insetBy(dx: 8, dy: 8),
                pointSize: 12,
                weight: .medium,
                color: DS.keyWhiteInk.withAlphaComponent(alpha),
                appearance: effectiveAppearance
            )
        }
    }
}

/// Horizontal scannable control card aligned directly beside its physical AU05 control.
private final class ControlRowTileView: NSView {
    override var isFlipped: Bool { true }

    let control: InputControl
    let compactTurn: Bool
    var onSelect: ((InputControl) -> Void)?

    var isSelected = false { didSet { needsDisplay = true } }
    var isHighlighted = false { didSet { needsDisplay = true } }

    private var shortAction: String = ""
    private var longAction: String?
    private var hovered = false
    private var tracking: NSTrackingArea?

    init(control: InputControl, compactTurn: Bool) {
        self.control = control
        self.compactTurn = compactTurn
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
            DS.accentInk.setStroke()
            path.lineWidth = 1.6
            path.stroke()
        } else if isSelected {
            DS.accentSoft.setFill()
            path.fill()
            DS.accentInk.withAlphaComponent(0.78).setStroke()
            path.lineWidth = 1.4
            path.stroke()
        } else {
            (hovered ? DS.wellHover : DS.well).setFill()
            path.fill()
            DS.wellStroke.setStroke()
            path.lineWidth = 0.75
            path.stroke()
        }

        let badgeRect = NSRect(x: 8, y: round((bounds.height - 20) / 2), width: 20, height: 20)
        drawControlBadge(in: badgeRect)

        var cursorX = badgeRect.maxX + 7

        // Subtle physical key tag (K1 / K2 / K3) for immediate hardware correspondence
        if control == .topButton || control == .middleButton || control == .bottomButton {
            let tagAttr: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 10.5, weight: .semibold),
                .foregroundColor: (isSelected || isHighlighted) ? DS.accentInk : NSColor.tertiaryLabelColor
            ]
            let tagStr = NSAttributedString(string: control.displayLabel, attributes: tagAttr)
            let tagSz = tagStr.size()
            tagStr.draw(at: NSPoint(x: cursorX, y: round((bounds.height - tagSz.height) / 2)))
            cursorX += ceil(tagSz.width) + 7
        }

        let para = NSMutableParagraphStyle()
        para.lineBreakMode = .byTruncatingTail

        let rightMargin: CGFloat = 10
        var availablePrimaryW = max(24, bounds.width - cursorX - rightMargin)

        // Right-aligned compact Long-Press indicator pill on pressable full-width rows
        if !compactTurn, let longAction, !longAction.isEmpty {
            let secFont = NSFont.systemFont(ofSize: 11, weight: .regular)
            let secAttr: [NSAttributedString.Key: Any] = [
                .font: secFont,
                .foregroundColor: NSColor.secondaryLabelColor,
                .paragraphStyle: para
            ]
            let measuredLongW = ceil((longAction as NSString).size(withAttributes: secAttr).width)
            let maxLongW = min(measuredLongW, floor((bounds.width - cursorX - rightMargin) * 0.48))
            let dotSize: CGFloat = 4.5
            let dotGap: CGFloat = 5
            let longTotalW = dotSize + dotGap + maxLongW

            let longStartX = bounds.width - rightMargin - longTotalW
            let dotRect = NSRect(x: longStartX, y: round((bounds.height - dotSize) / 2), width: dotSize, height: dotSize)
            DS.accentInk.withAlphaComponent(isSelected ? 0.92 : 0.65).setFill()
            NSBezierPath(ovalIn: dotRect).fill()

            let secStr = NSAttributedString(string: longAction, attributes: secAttr)
            let secH = ceil(secStr.size().height)
            secStr.draw(in: NSRect(
                x: longStartX + dotSize + dotGap,
                y: round((bounds.height - secH) / 2),
                width: maxLongW,
                height: secH
            ))

            availablePrimaryW = max(28, longStartX - cursorX - 10)
        }

        let primaryFont = NSFont.systemFont(ofSize: compactTurn ? 11.5 : 12.5, weight: (isSelected || isHighlighted) ? .semibold : .medium)
        let primaryStr = NSAttributedString(string: shortAction, attributes: [
            .font: primaryFont,
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: para
        ])
        let primaryH = ceil(primaryStr.size().height)
        primaryStr.draw(in: NSRect(
            x: cursorX,
            y: round((bounds.height - primaryH) / 2),
            width: availablePrimaryW,
            height: primaryH
        ))
    }

    private func drawControlBadge(in rect: NSRect) {
        switch control {
        case .topButton, .middleButton, .bottomButton:
            let cap = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 4.5, yRadius: 4.5)
            NSGradient(starting: DS.keyWhiteTop, ending: DS.keyWhiteBottom)?.draw(in: cap, angle: 90)
            NSColor.black.withAlphaComponent(0.16).setStroke()
            cap.lineWidth = 0.65
            cap.stroke()

            DS.drawTintedSymbol(
                DS.hardwareSymbolName(for: control),
                in: rect.insetBy(dx: 4, dy: 4),
                pointSize: 9.5,
                weight: .semibold,
                color: DS.keyWhiteInk,
                appearance: effectiveAppearance
            )

        case .knobPress:
            let circle = rect.insetBy(dx: 1, dy: 1)
            let face = NSBezierPath(ovalIn: circle)
            NSGradient(starting: DS.silverBodyTop, ending: DS.silverBodyBottom)?.draw(in: face, angle: 50)
            NSColor.black.withAlphaComponent(0.22).setStroke()
            face.lineWidth = 0.65
            face.stroke()

            let cx = circle.midX, cy = circle.midY, r = circle.width / 2
            for deg in [45.0, 135.0, 225.0, 315.0] {
                let rad = CGFloat(deg * .pi / 180.0)
                let tick = NSBezierPath()
                tick.move(to: NSPoint(x: cx + cos(rad) * r * 0.54, y: cy + sin(rad) * r * 0.54))
                tick.line(to: NSPoint(x: cx + cos(rad) * r * 0.80, y: cy + sin(rad) * r * 0.80))
                tick.lineWidth = 0.85
                tick.lineCapStyle = .round
                NSColor(calibratedWhite: 0.30, alpha: 0.78).setStroke()
                tick.stroke()
            }

        case .knobLeft, .knobRight:
            let color: NSColor = (isSelected || isHighlighted) ? DS.accentInk : .secondaryLabelColor
            DS.drawTintedSymbol(
                DS.hardwareSymbolName(for: control),
                in: rect.insetBy(dx: 3, dy: 3),
                pointSize: 11.5,
                weight: .semibold,
                color: color,
                appearance: effectiveAppearance
            )
        }
    }
}
