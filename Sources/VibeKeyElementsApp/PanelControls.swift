import AppKit
import VibeKeyCore

final class PanelButton: NSButton {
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

private final class PanelSurface: NSView {
    var color = NSColor.controlBackgroundColor

    override func draw(_ dirtyRect: NSRect) {
        color.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 14, yRadius: 14).fill()
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

final class PanelCanvas: NSView {
    override var isFlipped: Bool { true }
    var y: CGFloat = 16
    var width: CGFloat { bounds.width }

    @discardableResult
    func add<T: NSView>(_ view: T, _ x: CGFloat, _ top: CGFloat, _ w: CGFloat, _ h: CGFloat) -> T {
        view.frame = NSRect(x: x, y: top, width: w, height: h)
        addSubview(view)
        return view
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
        label(text, 18, y + 24, width - 36, weight: .semibold)
        y += 40
    }

    @discardableResult
    func button(_ title: String, _ x: CGFloat, _ center: CGFloat, _ w: CGFloat, symbol: String? = nil,
                action: @escaping (PanelButton) -> Void) -> PanelButton {
        add(PanelButton(title, symbol: symbol, action: action), x, center - 15, w, 30)
    }
}
