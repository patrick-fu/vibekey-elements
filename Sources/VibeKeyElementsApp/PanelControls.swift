import AppKit
import VibeKeyCore

class PanelButton: NSButton {
    var invoke: ((PanelButton) -> Void)?
    var onPress: ((ButtonPhase) -> Void)?

    init(_ title: String, symbol: String? = nil, action: @escaping (PanelButton) -> Void) {
        super.init(frame: .zero)
        self.title = title
        bezelStyle = .rounded
        if let symbol {
            image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            imagePosition = title.isEmpty ? .imageOnly : .imageLeading
        }
        invoke = action
        target = self
        self.action = #selector(run)
    }

    required init?(coder: NSCoder) { fatalError() }

    @objc private func run() { invoke?(self) }

    override func mouseDown(with event: NSEvent) {
        guard let onPress, isEnabled else { return super.mouseDown(with: event) }
        onPress(.down)
    }

    override func mouseUp(with event: NSEvent) {
        if let onPress { onPress(.up) }
        else { super.mouseUp(with: event) }
    }
}

final class PanelMenuItem: NSMenuItem {
    private let choose: () -> Void

    init(_ title: String, selected: Bool = false, choose: @escaping () -> Void) {
        self.choose = choose
        super.init(title: title, action: #selector(run), keyEquivalent: "")
        target = self
        state = selected ? .on : .off
    }

    required init(coder: NSCoder) { fatalError() }
    @objc private func run() { choose() }
}

final class MappingButton: PanelButton {
    var isUnassigned = false
    private var hover = false
    private var area: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let area { removeTrackingArea(area) }
        let tracking = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                      owner: self, userInfo: nil)
        addTrackingArea(tracking)
        area = tracking
    }

    override func mouseEntered(with event: NSEvent) { hover = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hover = false; needsDisplay = true }

    override func draw(_ dirtyRect: NSRect) {
        let active = hover || isHighlighted || window?.firstResponder === self
        if active {
            NSColor.controlAccentColor.withAlphaComponent(isHighlighted ? 0.18 : 0.09).setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 7, yRadius: 7).fill()
        }
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        let ink = active ? NSColor.controlAccentColor : isUnassigned ? .secondaryLabelColor : .labelColor
        let measure = bounds.width - 28
        let normal = NSFont.systemFont(ofSize: 13)
        let compact = (title as NSString).size(withAttributes: [.font: normal]).width > measure
        let name = NSAttributedString(string: title, attributes: [
            .font: compact ? NSFont.systemFont(ofSize: 12) : normal, .foregroundColor: ink, .paragraphStyle: style
        ])
        let height = ceil(name.size().height)
        name.draw(in: NSRect(x: 8, y: round((bounds.height - height) / 2), width: measure, height: height))
        let x = bounds.maxX - 12
        let y = bounds.midY
        let chevron = NSBezierPath()
        let dy: CGFloat = isFlipped ? 1.5 : -1.5
        chevron.move(to: NSPoint(x: x - 3, y: y - dy))
        chevron.line(to: NSPoint(x: x, y: y + dy))
        chevron.line(to: NSPoint(x: x + 3, y: y - dy))
        chevron.lineCapStyle = .round
        chevron.lineJoinStyle = .round
        chevron.lineWidth = 1.3
        (active ? NSColor.controlAccentColor : NSColor.secondaryLabelColor.withAlphaComponent(0.65)).setStroke()
        chevron.stroke()
    }
}

final class DeviceKey: NSView {
    var key: InputControl = .topButton

    override func draw(_ dirtyRect: NSRect) {
        if key == .knobPress {
            let face = NSBezierPath(ovalIn: bounds.insetBy(dx: 4, dy: 1))
            NSGradient(starting: .init(white: 0.96, alpha: 1), ending: .init(white: 0.60, alpha: 1))?.draw(in: face, angle: 60)
            NSColor.black.withAlphaComponent(0.3).setStroke()
            face.lineWidth = 0.7
            face.stroke()
            NSColor.darkGray.setFill()
            NSBezierPath(roundedRect: NSRect(x: bounds.midX - 0.9, y: bounds.height - 7, width: 1.8, height: 4),
                         xRadius: 0.9, yRadius: 0.9).fill()
            return
        }
        let orange = key == .topButton
        let body = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 5, yRadius: 5)
        (orange ? NSColor(red: 0.78, green: 0.31, blue: 0.05, alpha: 1) : .secondaryLabelColor).setFill()
        body.fill()
        let face = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 1.5).offsetBy(dx: 0, dy: 1), xRadius: 5, yRadius: 5)
        let light = orange ? NSColor(red: 1, green: 0.65, blue: 0.3, alpha: 1) : .white
        let shade = orange ? NSColor(red: 1, green: 0.49, blue: 0.12, alpha: 1) : .init(white: 0.88, alpha: 1)
        NSGradient(starting: shade, ending: light)?.draw(in: face, angle: 90)
        NSColor.black.withAlphaComponent(0.18).setStroke()
        body.lineWidth = 0.6
        body.stroke()
        let text = NSAttributedString(string: key.displayLabel, attributes: [
            .font: NSFont.monospacedSystemFont(ofSize: 10.5, weight: .semibold), .foregroundColor: NSColor(white: 0.18, alpha: 1)
        ])
        text.draw(at: NSPoint(x: round((bounds.width - text.size().width) / 2), y: round((bounds.height - text.size().height) / 2) + 1))
    }
}

private final class PanelSurface: NSView {
    var color = NSColor.controlBackgroundColor

    override func draw(_ dirtyRect: NSRect) {
        let panel = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 12, yRadius: 12)
        color.setFill()
        panel.fill()
        if effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua {
            NSColor.white.withAlphaComponent(0.058).setFill()
            panel.fill()
        }
        NSColor.separatorColor.withAlphaComponent(0.085).setStroke()
        panel.lineWidth = 0.75
        panel.stroke()
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

final class PanelCanvas: NSView {
    override var isFlipped: Bool { true }
    static let row: CGFloat = 42
    var y: CGFloat = 16
    var width: CGFloat { bounds.width }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()
        if effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .aqua {
            NSColor.black.withAlphaComponent(0.045).setFill()
            bounds.fill()
        }
    }

    @discardableResult
    func add<T: NSView>(_ view: T, _ x: CGFloat, _ top: CGFloat, _ w: CGFloat, _ h: CGFloat) -> T {
        view.frame = NSRect(x: x, y: top, width: w, height: h)
        addSubview(view)
        return view
    }

    func deviceIcon(at top: CGFloat) {
        let icon = NSImageView()
        icon.image = NSImage(named: "VibeKey") ?? NSApp.applicationIconImage
        icon.imageScaling = .scaleProportionallyUpOrDown
        add(icon, 12, top, 46, 46)
    }

    func surface(_ height: CGFloat, color: NSColor = .controlBackgroundColor) {
        add(PanelSurface(), 16, y, width - 32, height).color = color
    }

    func divider() {
        let box = NSBox()
        box.boxType = .separator
        add(box, 28, y, width - 56, 1)
    }

    @discardableResult
    func label(_ text: String, _ x: CGFloat, _ center: CGFloat, _ w: CGFloat,
               size: CGFloat = 13, weight: NSFont.Weight = .regular,
               color: NSColor = .labelColor) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: size, weight: weight)
        label.textColor = color
        label.lineBreakMode = .byTruncatingTail
        label.maximumNumberOfLines = 1
        let h = ceil(label.intrinsicContentSize.height)
        if label.intrinsicContentSize.width > w { label.toolTip = text }
        return add(label, x, round(center - h / 2), w, h)
    }

    @discardableResult
    func message(_ text: String, color: NSColor = .labelColor, inset: CGFloat = 28, reserve: CGFloat = 0) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: text)
        field.textColor = color
        field.font = .systemFont(ofSize: 13)
        field.preferredMaxLayoutWidth = width - 2 * inset - reserve
        let h = ceil(field.fittingSize.height)
        add(field, inset, y, field.preferredMaxLayoutWidth, h)
        y += h
        return field
    }

    func section(_ text: String) {
        label(text, 18, y + 19, width - 36, size: 12, weight: .medium, color: .secondaryLabelColor)
        y += 34
    }

    @discardableResult
    func button(_ title: String, _ x: CGFloat, _ center: CGFloat, _ w: CGFloat, symbol: String? = nil,
                action: @escaping (PanelButton) -> Void) -> PanelButton {
        add(PanelButton(title, symbol: symbol, action: action), x, center - 15, w, 30)
    }
}
