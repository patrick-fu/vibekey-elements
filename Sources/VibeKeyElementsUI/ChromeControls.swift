import AppKit
import CoreGraphics
import VibeKeyCore

final class MenuActionItem: NSMenuItem {
    private let choose: () -> Void

    init(_ title: String, symbol: String? = nil, selected: Bool = false, choose: @escaping () -> Void) {
        self.choose = choose
        super.init(title: title, action: #selector(run), keyEquivalent: "")
        target = self
        state = selected ? .on : .off
        if let symbol {
            image = DS.symbolImage(symbol, pointSize: 12, weight: .medium)
        }
    }

    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    @objc private func run() { choose() }
}

final class PillButton: NSButton {
    enum Style {
        case secondary
        case primary
        case destructive
        case ghost
        case iconWell
        case accentPill
    }

    var onClick: ((PillButton) -> Void)?
    var style: Style = .secondary { didSet { needsDisplay = true } }
    var symbolName: String? { didSet { needsDisplay = true } }
    var iconTintOverride: NSColor? { didSet { needsDisplay = true } }
    var isToggledOn: Bool = false { didSet { needsDisplay = true } }
    var cornerRadius: CGFloat = DS.Radius.control

    private var hovered = false
    private var tracking: NSTrackingArea?

    override var isFlipped: Bool { true }

    init(
        title: String,
        symbol: String? = nil,
        style: Style = .secondary,
        action: @escaping (PillButton) -> Void
    ) {
        self.style = style
        self.symbolName = symbol
        self.onClick = action
        super.init(frame: .zero)
        self.title = title
        isBordered = false
        focusRingType = .none
        setButtonType(.momentaryChange)
        target = self
        self.action = #selector(handleClick)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func handleClick() {
        guard isEnabled else { return }
        onClick?(self)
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

    override func mouseEntered(with event: NSEvent) {
        hovered = true
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        hovered = false
        needsDisplay = true
    }

    override var intrinsicContentSize: NSSize {
        let font = NSFont.systemFont(ofSize: 12, weight: style == .primary || style == .destructive || style == .accentPill ? .medium : .regular)
        let textW = title.isEmpty ? 0 : ceil((title as NSString).size(withAttributes: [.font: font]).width)
        let iconW: CGFloat = symbolName != nil ? 14 : 0
        let gap: CGFloat = (!title.isEmpty && symbolName != nil) ? 5 : 0
        let pad: CGFloat = title.isEmpty ? 12 : 26
        return NSSize(width: max(28, textW + iconW + gap + pad), height: 28)
    }

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
        let active = isEnabled && (hovered || isHighlighted)
        let alpha: CGFloat = isEnabled ? 1.0 : 0.45

        let bg: NSColor
        let border: NSColor?
        let fg: NSColor

        switch style {
        case .primary:
            bg = NSColor.controlAccentColor.withAlphaComponent(isHighlighted ? 0.82 : (hovered ? 0.92 : 1.0))
            border = nil
            fg = .white
        case .destructive:
            bg = NSColor.systemRed.withAlphaComponent(isHighlighted ? 0.82 : (hovered ? 0.92 : 1.0))
            border = nil
            fg = .white
        case .accentPill:
            if isToggledOn {
                bg = NSColor.controlAccentColor.withAlphaComponent(isHighlighted ? 0.82 : (hovered ? 0.92 : 1.0))
                border = nil
                fg = .white
            } else {
                bg = active ? DS.wellHover : DS.well
                border = DS.wellStroke
                fg = .labelColor
            }
        case .secondary:
            bg = isHighlighted ? DS.wellHover : (hovered ? DS.wellHover : DS.well)
            border = DS.wellStroke
            fg = .labelColor
        case .iconWell:
            if isToggledOn {
                bg = DS.accentSoft
                border = DS.accentInk.withAlphaComponent(0.65)
                fg = DS.accentInk
            } else {
                bg = active ? DS.wellHover : DS.well
                border = DS.wellStroke
                fg = active ? .labelColor : .secondaryLabelColor
            }
        case .ghost:
            bg = active ? DS.wellHover.withAlphaComponent(0.85) : .clear
            border = nil
            fg = isToggledOn ? DS.accentInk : (active ? .labelColor : .secondaryLabelColor)
        }

        bg.withAlphaComponent(bg.alphaComponent * alpha).setFill()
        path.fill()

        if let border {
            border.withAlphaComponent(border.alphaComponent * alpha).setStroke()
            path.lineWidth = 0.75
            path.stroke()
        }

        let fontWeight: NSFont.Weight = (style == .primary || style == .destructive || (style == .accentPill && isToggledOn)) ? .medium : .regular
        let font = NSFont.systemFont(ofSize: 12, weight: fontWeight)
        let ink = fg.withAlphaComponent(alpha)

        let iconImage = symbolName.flatMap { DS.symbolImage($0, pointSize: title.isEmpty ? 12 : 11.5, weight: .medium) }
        let iconSize: CGFloat = iconImage != nil ? 13 : 0
        let gap: CGFloat = (iconImage != nil && !title.isEmpty) ? 5 : 0

        let styleP = NSMutableParagraphStyle()
        styleP.lineBreakMode = .byTruncatingTail
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: ink,
            .paragraphStyle: styleP
        ]
        let maxTextW = max(0, bounds.width - 14 - iconSize - gap)
        let rawTextSize = title.isEmpty ? .zero : (title as NSString).size(withAttributes: attrs)
        let textW = min(ceil(rawTextSize.width), maxTextW)
        let totalW = iconSize + gap + textW
        var cursorX = round((bounds.width - totalW) / 2)

        if let iconImage {
            let baseIconColor = iconTintOverride ?? ink
            var resolvedBase = baseIconColor
            effectiveAppearance.performAsCurrentDrawingAppearance {
                resolvedBase = baseIconColor.usingColorSpace(.deviceRGB) ?? baseIconColor
            }
            let iconColor = resolvedBase.withAlphaComponent(resolvedBase.alphaComponent * alpha)
            let tinted = tintImage(iconImage, color: iconColor)
            let imgSize = tinted.size
            let scale = min(13 / max(1, imgSize.width), 13 / max(1, imgSize.height), 1.0)
            let drawW = imgSize.width * scale
            let drawH = imgSize.height * scale
            let iconRect = NSRect(
                x: round(cursorX + (iconSize - drawW) / 2),
                y: round((bounds.height - drawH) / 2),
                width: drawW,
                height: drawH
            )
            tinted.draw(in: iconRect)
            cursorX += iconSize + gap
        }

        if !title.isEmpty {
            let textH = ceil(rawTextSize.height)
            let textRect = NSRect(
                x: cursorX,
                y: round((bounds.height - textH) / 2),
                width: textW,
                height: textH
            )
            NSAttributedString(string: title, attributes: attrs).draw(in: textRect)
        }
    }

    private func tintImage(_ image: NSImage, color: NSColor) -> NSImage {
        var resolved = color
        effectiveAppearance.performAsCurrentDrawingAppearance {
            resolved = color.usingColorSpace(.deviceRGB) ?? color
        }
        let copy = NSImage(size: image.size)
        copy.lockFocus()
        let rect = NSRect(origin: .zero, size: image.size)
        image.draw(in: rect)
        resolved.set()
        rect.fill(using: .sourceIn)
        copy.unlockFocus()
        return copy
    }
}

final class ActionPickerPill: NSButton {
    var onOpen: ((ActionPickerPill) -> Void)?
    var leadingSymbol: String? { didSet { needsDisplay = true } }
    var isMutedValue: Bool = false { didSet { needsDisplay = true } }
    var isEmphasized: Bool = false { didSet { needsDisplay = true } }
    var trailingAccessoryReserve: CGFloat = 0 { didSet { needsDisplay = true } }

    private var hovered = false
    private var tracking: NSTrackingArea?

    override var isFlipped: Bool { true }

    init(title: String, symbol: String? = nil, onOpen: @escaping (ActionPickerPill) -> Void) {
        self.leadingSymbol = symbol
        self.onOpen = onOpen
        super.init(frame: .zero)
        self.title = title
        isBordered = false
        focusRingType = .none
        setButtonType(.momentaryChange)
        target = self
        action = #selector(trigger)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func trigger() {
        guard isEnabled else { return }
        onOpen?(self)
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

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: rect, xRadius: DS.Radius.control, yRadius: DS.Radius.control)
        let active = isEnabled && (hovered || isHighlighted || window?.firstResponder === self)
        let alpha: CGFloat = isEnabled ? 1.0 : 0.48

        let fill: NSColor = isEmphasized ? DS.accentSoft : (active ? DS.wellHover : DS.well)
        let stroke: NSColor = isEmphasized
            ? NSColor.controlAccentColor.withAlphaComponent(0.55)
            : (active ? NSColor.controlAccentColor.withAlphaComponent(0.35) : DS.wellStroke)

        fill.withAlphaComponent(fill.alphaComponent * alpha).setFill()
        path.fill()
        stroke.withAlphaComponent(stroke.alphaComponent * alpha).setStroke()
        path.lineWidth = isEmphasized ? 1.1 : 0.75
        path.stroke()

        var leftX: CGFloat = 9
        let iconInk = (isEmphasized ? DS.accentInk : NSColor.secondaryLabelColor).withAlphaComponent(alpha)
        if let leadingSymbol, let img = DS.symbolImage(leadingSymbol, pointSize: 11.5, weight: .medium) {
            let tinted = NSImage(size: img.size)
            tinted.lockFocus()
            let r = NSRect(origin: .zero, size: img.size)
            img.draw(in: r)
            iconInk.set()
            r.fill(using: .sourceIn)
            tinted.unlockFocus()
            let scale = min(13 / max(1, img.size.width), 13 / max(1, img.size.height), 1.0)
            let w = img.size.width * scale
            let h = img.size.height * scale
            tinted.draw(in: NSRect(x: round(leftX + (13 - w) / 2), y: round((bounds.height - h) / 2), width: w, height: h))
            leftX += 18
        }

        let rightReserve: CGFloat = 22 + trailingAccessoryReserve
        let textW = max(12, bounds.width - leftX - rightReserve)
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        let ink = (isEmphasized ? DS.accentInk : (isMutedValue ? NSColor.secondaryLabelColor : NSColor.labelColor))
            .withAlphaComponent(alpha)
        let normalFont = NSFont.systemFont(ofSize: 12.5, weight: isMutedValue ? .regular : .medium)
        let needsCompact = (title as NSString).size(withAttributes: [.font: normalFont]).width > textW
        let font = needsCompact ? NSFont.systemFont(ofSize: 11.5, weight: isMutedValue ? .regular : .medium) : normalFont
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink, .paragraphStyle: style]
        let attrStr = NSAttributedString(string: title, attributes: attrs)
        let textH = ceil(attrStr.size().height)
        attrStr.draw(in: NSRect(x: leftX, y: round((bounds.height - textH) / 2), width: textW, height: textH))

        // Subtle dual chevron indicator
        let cx = bounds.maxX - 12
        let cy = bounds.midY
        let chevron = NSBezierPath()
        chevron.move(to: NSPoint(x: cx - 3, y: cy - 2.2))
        chevron.line(to: NSPoint(x: cx, y: cy - 5.0))
        chevron.line(to: NSPoint(x: cx + 3, y: cy - 2.2))
        chevron.move(to: NSPoint(x: cx - 3, y: cy + 2.2))
        chevron.line(to: NSPoint(x: cx, y: cy + 5.0))
        chevron.line(to: NSPoint(x: cx + 3, y: cy + 2.2))
        chevron.lineWidth = 1.2
        chevron.lineCapStyle = .round
        chevron.lineJoinStyle = .round
        (active || isEmphasized ? DS.accentInk : NSColor.secondaryLabelColor.withAlphaComponent(0.75))
            .withAlphaComponent(alpha)
            .setStroke()
        chevron.stroke()
    }
}

final class SegmentedModeControl: NSView {
    struct Segment {
        let id: String
        let title: String
        let symbol: String
        let showAttentionDot: Bool
    }

    override var isFlipped: Bool { true }

    var segments: [Segment] = [] {
        didSet {
            rebuildButtons()
            needsDisplay = true
        }
    }

    var selectedIndex: Int = 0 {
        didSet {
            updateSegmentStates()
            needsDisplay = true
        }
    }

    var onSelect: ((Int) -> Void)?

    private var segmentButtons: [SegmentItemButton] = []

    func idealWidth(compact: Bool = false) -> CGFloat {
        let font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
        var total: CGFloat = 6
        for seg in segments {
            let textW = compact ? 0 : ceil((seg.title as NSString).size(withAttributes: [.font: font]).width)
            let itemW = compact ? 34 : max(62, textW + 30)
            total += itemW
        }
        return total
    }

    override func layout() {
        super.layout()
        guard !segments.isEmpty else { return }
        let compact = bounds.width < idealWidth(compact: false) - 18
        let font = NSFont.systemFont(ofSize: 11.5, weight: .medium)
        let weights: [CGFloat] = segments.map { seg in
            if compact { return 1 }
            return max(58, ceil((seg.title as NSString).size(withAttributes: [.font: font]).width) + 28)
        }
        let weightSum = max(1, weights.reduce(0, +))
        let innerW = bounds.width - 6
        var x: CGFloat = 3
        for (i, button) in segmentButtons.enumerated() {
            let w = i == segmentButtons.count - 1 ? (bounds.width - 3 - x) : round(innerW * (weights[i] / weightSum))
            button.compact = compact
            button.frame = NSRect(x: x, y: 3, width: max(26, w), height: bounds.height - 6)
            x += w
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: rect, xRadius: DS.Radius.tray, yRadius: DS.Radius.tray)
        DS.pillTrack.setFill()
        path.fill()
        DS.wellStroke.setStroke()
        path.lineWidth = 0.75
        path.stroke()
    }

    private func rebuildButtons() {
        segmentButtons.forEach { $0.removeFromSuperview() }
        segmentButtons = segments.enumerated().map { index, segment in
            let btn = SegmentItemButton(segment: segment) { [weak self] in
                guard let self, self.selectedIndex != index else { return }
                self.selectedIndex = index
                self.onSelect?(index)
            }
            btn.identifier = NSUserInterfaceItemIdentifier(segment.id)
            btn.setAccessibilityLabel(segment.title)
            addSubview(btn)
            return btn
        }
        updateSegmentStates()
        needsLayout = true
    }

    private func updateSegmentStates() {
        for (index, btn) in segmentButtons.enumerated() {
            btn.isSelectedSegment = (index == selectedIndex)
        }
    }
}

private final class SegmentItemButton: NSButton {
    let segment: SegmentedModeControl.Segment
    private let onActivate: () -> Void
    var isSelectedSegment = false { didSet { needsDisplay = true } }
    var compact = false { didSet { needsDisplay = true } }
    private var hovered = false
    private var tracking: NSTrackingArea?

    override var isFlipped: Bool { true }

    init(segment: SegmentedModeControl.Segment, onActivate: @escaping () -> Void) {
        self.segment = segment
        self.onActivate = onActivate
        super.init(frame: .zero)
        isBordered = false
        focusRingType = .none
        title = segment.title
        toolTip = segment.title
        target = self
        action = #selector(pressed)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func pressed() { onActivate() }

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

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: rect, xRadius: 6.5, yRadius: 6.5)

        if isSelectedSegment {
            DS.pillSelected.setFill()
            path.fill()
            DS.cardStroke.setStroke()
            path.lineWidth = 0.75
            path.stroke()
        } else if hovered {
            NSColor.labelColor.withAlphaComponent(0.05).setFill()
            path.fill()
        }

        let ink: NSColor = isSelectedSegment ? .labelColor : (hovered ? .labelColor.withAlphaComponent(0.85) : .secondaryLabelColor)
        let iconColor: NSColor = isSelectedSegment ? DS.accentInk : ink
        let font = NSFont.systemFont(ofSize: 11.5, weight: isSelectedSegment ? .semibold : .medium)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink]

        let icon = DS.symbolImage(segment.symbol, pointSize: 11.5, weight: isSelectedSegment ? .semibold : .medium)
        let iconW: CGFloat = icon != nil ? 13 : 0
        let textW: CGFloat = compact ? 0 : ceil((segment.title as NSString).size(withAttributes: attrs).width)
        let gap: CGFloat = (!compact && icon != nil) ? 4 : 0
        let totalW = iconW + gap + textW
        var x = round((bounds.width - totalW) / 2)

        if let icon {
            let tinted = NSImage(size: icon.size)
            tinted.lockFocus()
            let r = NSRect(origin: .zero, size: icon.size)
            icon.draw(in: r)
            iconColor.set()
            r.fill(using: .sourceIn)
            tinted.unlockFocus()
            let scale = min(13 / max(1, icon.size.width), 13 / max(1, icon.size.height), 1.0)
            let w = icon.size.width * scale
            let h = icon.size.height * scale
            tinted.draw(in: NSRect(x: round(x + (13 - w) / 2), y: round((bounds.height - h) / 2), width: w, height: h))
            x += iconW + gap
        }

        if !compact {
            let textH = ceil((segment.title as NSString).size(withAttributes: attrs).height)
            NSAttributedString(string: segment.title, attributes: attrs)
                .draw(in: NSRect(x: x, y: round((bounds.height - textH) / 2), width: textW, height: textH))
        }

        if segment.showAttentionDot {
            let dot = NSBezierPath(ovalIn: NSRect(x: bounds.maxX - 8, y: 4, width: 5, height: 5))
            NSColor.systemOrange.setFill()
            dot.fill()
        }
    }
}

public final class ShortcutRecorderField: NSButton {
    private let strings: VibeKeyStrings
    private let allowStandaloneModifier: Bool
    private var recordingBuffer: ShortcutRecordingBuffer
    private let captureSession = ShortcutCaptureSession()
    private var idleTitle: String
    public private(set) var recordedAction: ActionConfig?
    public var onRecorded: ((ActionConfig) -> Void)?
    public var onRecordingStateChanged: ((Bool) -> Void)?
    public private(set) var isRecording = false
    public var isHardwareTapActive: Bool { captureSession.isTapActive }

    override public var isFlipped: Bool { true }

    public init(displayText: String, strings: VibeKeyStrings = .current, allowStandaloneModifier: Bool = false) {
        self.strings = strings
        self.allowStandaloneModifier = allowStandaloneModifier
        self.recordingBuffer = ShortcutRecordingBuffer(allowStandaloneModifier: allowStandaloneModifier)
        self.idleTitle = displayText
        super.init(frame: NSRect(x: 0, y: 0, width: 320, height: 32))
        isBordered = false
        focusRingType = .none
        setButtonType(.momentaryChange)
        font = .monospacedSystemFont(ofSize: 12.5, weight: .medium)
        title = displayText
        lineBreakMode = .byTruncatingMiddle
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override public var acceptsFirstResponder: Bool { true }

    override public func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            stopRecordingSilently()
        }
    }

    override public func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        if resigned, isRecording {
            stopRecordingSilently()
        }
        return resigned
    }

    public func beginRecording() {
        startRecording()
    }

    public func cancelRecording() {
        guard isRecording else { return }
        stopRecording(message: strings[.recorderCancelled])
    }

    public func stopRecordingSilently() {
        captureSession.stop()
        guard isRecording else { return }
        recordingBuffer = ShortcutRecordingBuffer(allowStandaloneModifier: allowStandaloneModifier)
        isRecording = false
        updateTitle(idleTitle)
        onRecordingStateChanged?(false)
    }

    override public func mouseDown(with event: NSEvent) {
        let wasRecording = isRecording
        if wasRecording {
            stopRecording(message: strings[.recorderCancelled])
        } else {
            window?.makeFirstResponder(self)
            startRecording()
        }
    }

    override public func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard isRecording, !isHardwareTapActive, event.type == .keyDown else {
            return super.performKeyEquivalent(with: event)
        }
        if !event.isARepeat {
            keyDown(with: event)
        }
        return true
    }

    override public func keyDown(with event: NSEvent) {
        if !isRecording { startRecording() }
        let flags = CGEventFlags(rawValue: UInt64(event.modifierFlags.rawValue))
        handleKeyDown(keyCode: CGKeyCode(event.keyCode), flags: flags)
    }

    override public func flagsChanged(with event: NSEvent) {
        let flags = CGEventFlags(rawValue: UInt64(event.modifierFlags.rawValue))
        handleFlagsChanged(flags: flags)
    }

    public func handleKeyDown(keyCode: CGKeyCode, flags: CGEventFlags) {
        if !isRecording { startRecording() }
        if keyCode == 0x35, ShortcutRecordingBuffer.modifiers(from: flags).isEmpty {
            stopRecording(message: strings[.recorderCancelled])
            return
        }
        complete(with: recordingBuffer.record(keyCode: keyCode, flags: flags))
    }

    public func handleFlagsChanged(flags: CGEventFlags) {
        if !isRecording {
            guard !ShortcutRecordingBuffer.modifiers(from: flags).isEmpty else { return }
            startRecording()
        }

        if let shortcut = recordingBuffer.recordModifierChange(flags: flags) {
            complete(with: shortcut)
        } else {
            updateTitle(recordingBuffer.partialDisplay.isEmpty ? strings[.recorderPrompt] : recordingBuffer.partialDisplay)
        }
    }

    override public func draw(_ dirtyRect: NSRect) {
        if isRecording {
            let haloRect = bounds.insetBy(dx: 1.5, dy: 1.5)
            let haloPath = NSBezierPath(roundedRect: haloRect, xRadius: DS.Radius.control, yRadius: DS.Radius.control)
            NSColor.controlAccentColor.withAlphaComponent(0.22).setStroke()
            haloPath.lineWidth = 3.0
            haloPath.stroke()

            let innerRect = bounds.insetBy(dx: 2.0, dy: 2.0)
            let innerPath = NSBezierPath(roundedRect: innerRect, xRadius: DS.Radius.control - 1, yRadius: DS.Radius.control - 1)
            DS.accentSoft.setFill()
            innerPath.fill()
            NSColor.controlAccentColor.setStroke()
            innerPath.lineWidth = 1.25
            innerPath.stroke()
        } else {
            let rect = bounds.insetBy(dx: 0.75, dy: 0.75)
            let path = NSBezierPath(roundedRect: rect, xRadius: DS.Radius.control, yRadius: DS.Radius.control)
            DS.card.setFill()
            path.fill()
            DS.cardStroke.setStroke()
            path.lineWidth = 0.75
            path.stroke()
        }

        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineBreakMode = .byTruncatingMiddle
        let ink: NSColor = isRecording ? DS.accentInk : (recordedAction != nil ? .labelColor : .secondaryLabelColor)
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font ?? NSFont.monospacedSystemFont(ofSize: 12.5, weight: .medium),
            .foregroundColor: ink,
            .paragraphStyle: style
        ]
        let text = NSAttributedString(string: title, attributes: attrs)
        let h = ceil(text.size().height)
        text.draw(in: NSRect(x: 12, y: round((bounds.height - h) / 2), width: bounds.width - 24, height: h))
    }

    private func startRecording() {
        recordingBuffer = ShortcutRecordingBuffer(allowStandaloneModifier: allowStandaloneModifier)
        isRecording = true
        updateTitle(strings[.recorderPrompt])
        onRecordingStateChanged?(true)
        if let window {
            captureSession.start(
                window: window,
                onKeyDown: { [weak self] keyCode, flags in
                    self?.handleKeyDown(keyCode: keyCode, flags: flags)
                },
                onFlagsChanged: { [weak self] flags in
                    self?.handleFlagsChanged(flags: flags)
                },
                onInterrupted: { [weak self] in
                    self?.stopRecordingSilently()
                }
            )
        }
    }

    private func stopRecording(message: String) {
        captureSession.stop()
        recordingBuffer = ShortcutRecordingBuffer(allowStandaloneModifier: allowStandaloneModifier)
        isRecording = false
        idleTitle = message
        updateTitle(message)
        onRecordingStateChanged?(false)
    }

    private func complete(with shortcut: RecordedShortcut?) {
        guard let shortcut else {
            updateTitle(strings[.recorderUnsupported])
            return
        }

        captureSession.stop()
        recordedAction = shortcut.actionConfig
        recordingBuffer = ShortcutRecordingBuffer(allowStandaloneModifier: allowStandaloneModifier)
        isRecording = false
        idleTitle = shortcut.display
        updateTitle(shortcut.display)
        onRecordingStateChanged?(false)
        onRecorded?(shortcut.actionConfig)
        window?.makeFirstResponder(nil)
    }

    private func updateTitle(_ text: String) {
        title = text
        needsDisplay = true
    }
}
