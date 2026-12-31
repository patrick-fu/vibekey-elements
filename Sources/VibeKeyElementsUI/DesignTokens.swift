import AppKit
import VibeKeyCore

public struct MappingSlot: Equatable, Hashable, Sendable {
    public let control: InputControl
    public let long: Bool

    public init(control: InputControl, long: Bool) {
        self.control = control
        self.long = long
    }

    public func action(in config: VibeKeyConfiguration) -> ActionConfig? {
        long ? config.longPressAction(for: control) : config.action(for: control)
    }

    public func title(_ strings: VibeKeyStrings) -> String {
        let key = control.displayName(in: strings.language)
        guard control.supportsLongPress else { return key }
        return key + " · " + strings[long ? .mappingHeaderLongPress : .mappingHeaderShortPress]
    }
}

enum DS {
    enum Space {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
    }

    enum Radius {
        static let card: CGFloat = 14
        static let chassis: CGFloat = 14
        static let tray: CGFloat = 9
        static let tile: CGFloat = 8
        static let control: CGFloat = 7
        static let keycap: CGFloat = 6
    }

    static func isDark(_ appearance: NSAppearance?) -> Bool {
        appearance?.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    }

    static func adaptive(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { appearance in
            isDark(appearance) ? dark : light
        }
    }

    static let canvas = adaptive(
        light: NSColor(calibratedRed: 0.945, green: 0.949, blue: 0.961, alpha: 1),
        dark: NSColor(calibratedRed: 0.114, green: 0.118, blue: 0.130, alpha: 1)
    )

    static let headerBg = adaptive(
        light: NSColor(calibratedRed: 0.972, green: 0.974, blue: 0.980, alpha: 1),
        dark: NSColor(calibratedRed: 0.135, green: 0.141, blue: 0.155, alpha: 1)
    )

    static let card = adaptive(
        light: NSColor(calibratedWhite: 1.0, alpha: 1),
        dark: NSColor(calibratedRed: 0.158, green: 0.165, blue: 0.180, alpha: 1)
    )

    static let cardStroke = adaptive(
        light: NSColor.black.withAlphaComponent(0.085),
        dark: NSColor.white.withAlphaComponent(0.095)
    )

    static let well = adaptive(
        light: NSColor(calibratedRed: 0.958, green: 0.962, blue: 0.972, alpha: 1),
        dark: NSColor(calibratedRed: 0.125, green: 0.130, blue: 0.143, alpha: 1)
    )

    static let wellHover = adaptive(
        light: NSColor(calibratedRed: 0.922, green: 0.930, blue: 0.946, alpha: 1),
        dark: NSColor(calibratedRed: 0.188, green: 0.197, blue: 0.216, alpha: 1)
    )

    static let wellStroke = adaptive(
        light: NSColor.black.withAlphaComponent(0.075),
        dark: NSColor.white.withAlphaComponent(0.08)
    )

    static let pillTrack = adaptive(
        light: NSColor.black.withAlphaComponent(0.065),
        dark: NSColor.black.withAlphaComponent(0.32)
    )

    static let pillSelected = adaptive(
        light: NSColor.white,
        dark: NSColor(calibratedRed: 0.235, green: 0.245, blue: 0.270, alpha: 1)
    )

    static let divider = adaptive(
        light: NSColor.black.withAlphaComponent(0.075),
        dark: NSColor.white.withAlphaComponent(0.08)
    )

    static let accentInk = adaptive(
        light: NSColor.controlAccentColor,
        dark: NSColor(calibratedRed: 0.43, green: 0.75, blue: 1.0, alpha: 1)
    )

    static let accentSoft = adaptive(
        light: NSColor.controlAccentColor.withAlphaComponent(0.11),
        dark: NSColor(calibratedRed: 0.22, green: 0.52, blue: 0.96, alpha: 0.22)
    )

    static let accentPress = adaptive(
        light: NSColor.controlAccentColor.withAlphaComponent(0.20),
        dark: NSColor.controlAccentColor.withAlphaComponent(0.32)
    )

    static let warningSoft = adaptive(
        light: NSColor.systemOrange.withAlphaComponent(0.11),
        dark: NSColor.systemOrange.withAlphaComponent(0.16)
    )

    static let warningStroke = adaptive(
        light: NSColor.systemOrange.withAlphaComponent(0.30),
        dark: NSColor.systemOrange.withAlphaComponent(0.36)
    )

    static let dangerSoft = adaptive(
        light: NSColor.systemRed.withAlphaComponent(0.08),
        dark: NSColor.systemRed.withAlphaComponent(0.15)
    )

    static let dangerStroke = adaptive(
        light: NSColor.systemRed.withAlphaComponent(0.26),
        dark: NSColor.systemRed.withAlphaComponent(0.36)
    )

    static let successSoft = adaptive(
        light: NSColor.systemGreen.withAlphaComponent(0.12),
        dark: NSColor.systemGreen.withAlphaComponent(0.18)
    )

    static let keyOrangeTop = NSColor(calibratedRed: 0.99, green: 0.45, blue: 0.13, alpha: 1)
    static let keyOrangeBottom = NSColor(calibratedRed: 0.89, green: 0.34, blue: 0.05, alpha: 1)
    static let keyOrangeLip = NSColor(calibratedRed: 0.67, green: 0.22, blue: 0.03, alpha: 1)
    static let keyOrangeText = NSColor(calibratedRed: 0.16, green: 0.08, blue: 0.03, alpha: 1)

    static let keyIvoryTop = NSColor(calibratedRed: 0.97, green: 0.96, blue: 0.94, alpha: 1)
    static let keyIvoryBottom = NSColor(calibratedRed: 0.89, green: 0.87, blue: 0.83, alpha: 1)
    static let keyIvoryLip = NSColor(calibratedRed: 0.70, green: 0.68, blue: 0.63, alpha: 1)
    static let keyIvoryText = NSColor(calibratedRed: 0.18, green: 0.19, blue: 0.21, alpha: 1)

    static let chassisTop = NSColor(calibratedRed: 0.178, green: 0.188, blue: 0.210, alpha: 1)
    static let chassisBottom = NSColor(calibratedRed: 0.112, green: 0.118, blue: 0.132, alpha: 1)

    static func symbolImage(
        _ name: String,
        pointSize: CGFloat = 13,
        weight: NSFont.Weight = .medium
    ) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
    }

    static func actionName(_ action: ActionConfig, long: Bool, strings: VibeKeyStrings) -> String {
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
            if case let .shellCommand(cmd) = action {
                let trimmed = cmd.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? strings[.shellAction] : "$ " + trimmed
            }
            name = ActionConfigTextCodec.encode(action).replacingOccurrences(of: " ", with: "")
        }
        return long && ActionPerformer.supportsHold(action) ? strings[.hold] + " " + name : name
    }

    static func actionSymbol(for action: ActionConfig?) -> String {
        guard let action else { return "minus.circle" }
        switch action {
        case .shellCommand:
            if PresetAction.allCases.contains(where: { $0.actionConfig == action }) {
                return "speaker.wave.2"
            }
            return "terminal"
        case .mouseWheel:
            return "computermouse"
        case let .keySequence(keys):
            return keys.isEmpty ? "nosign" : "keyboard"
        }
    }

    static func isCustomAction(_ action: ActionConfig?) -> Bool {
        guard let action else { return false }
        return !PresetAction.allCases.contains { $0.actionConfig == action }
    }

    static func isShellCommand(_ action: ActionConfig?) -> Bool {
        guard let action, isCustomAction(action) else { return false }
        if case .shellCommand = action { return true }
        return false
    }

    static func formatPercent(_ percent: UInt16, language: VibeKeyLanguage) -> String {
        language == .french ? "\(percent)\u{202F}%" : "\(percent)%"
    }

    static func batterySymbol(for battery: VibeKeyBatteryStatus) -> String {
        if battery.isCharging { return "battery.100.bolt" }
        let step = min(4, (Int(battery.percent) + 12) / 25) * 25
        return "battery.\(step)"
    }

    static func makeLabel(
        _ text: String,
        size: CGFloat = 13,
        weight: NSFont.Weight = .regular,
        color: NSColor = .labelColor,
        tabular: Bool = false,
        alignment: NSTextAlignment = .left
    ) -> NSTextField {
        let field = NSTextField(labelWithString: text)
        field.font = tabular
            ? NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
            : NSFont.systemFont(ofSize: size, weight: weight)
        field.textColor = color
        field.alignment = alignment
        field.lineBreakMode = .byTruncatingTail
        field.maximumNumberOfLines = 1
        return field
    }

    static func makeWrappingLabel(
        _ text: String,
        width: CGFloat,
        size: CGFloat = 12,
        weight: NSFont.Weight = .regular,
        color: NSColor = .secondaryLabelColor
    ) -> NSTextField {
        let maxW = max(40, width)
        let field = NSTextField(wrappingLabelWithString: text)
        field.font = NSFont.systemFont(ofSize: size, weight: weight)
        field.textColor = color
        field.maximumNumberOfLines = 0
        field.lineBreakMode = .byWordWrapping
        field.preferredMaxLayoutWidth = maxW
        let measured = field.cell?.cellSize(forBounds: NSRect(x: 0, y: 0, width: maxW, height: 10000)).height
            ?? field.fittingSize.height
        field.frame = NSRect(x: 0, y: 0, width: maxW, height: ceil(measured) + 2)
        return field
    }

    static func measureSingleLineWidth(_ text: String, font: NSFont) -> CGFloat {
        ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

final class SurfaceCardView: NSView {
    enum Tone {
        case standard
        case warning
        case danger
    }

    override var isFlipped: Bool { true }
    var radius: CGFloat = DS.Radius.card
    var tone: Tone = .standard

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

        switch tone {
        case .standard:
            DS.card.setFill()
            path.fill()
            DS.cardStroke.setStroke()
        case .warning:
            DS.warningSoft.setFill()
            path.fill()
            DS.warningStroke.setStroke()
        case .danger:
            DS.dangerSoft.setFill()
            path.fill()
            DS.dangerStroke.setStroke()
        }
        path.lineWidth = 0.75
        path.stroke()
    }
}

final class InsetWellView: NSView {
    enum Tone {
        case neutral
        case accent
        case danger
    }

    override var isFlipped: Bool { true }
    var radius: CGFloat = DS.Radius.tray
    var tone: Tone = .neutral

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        switch tone {
        case .neutral:
            DS.well.setFill()
            path.fill()
            DS.wellStroke.setStroke()
        case .accent:
            DS.accentSoft.setFill()
            path.fill()
            NSColor.controlAccentColor.withAlphaComponent(0.32).setStroke()
        case .danger:
            DS.dangerSoft.setFill()
            path.fill()
            DS.dangerStroke.setStroke()
        }
        path.lineWidth = 0.75
        path.stroke()
    }
}

final class HairlineDivider: NSView {
    override func draw(_ dirtyRect: NSRect) {
        DS.divider.setFill()
        bounds.fill()
    }
}

final class AU05AppBadgeView: NSView {
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let radius = rect.width * 0.24
        let body = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        NSGradient(starting: DS.chassisTop, ending: DS.chassisBottom)?.draw(in: body, angle: 90)
        NSColor.white.withAlphaComponent(0.14).setStroke()
        body.lineWidth = 0.75
        body.stroke()

        let keyW = rect.width * 0.24
        let keyH = rect.height * 0.21
        let keyX = rect.minX + rect.width * 0.14
        let keyGap = rect.height * 0.06
        let startY = rect.minY + (rect.height - (keyH * 3 + keyGap * 2)) / 2

        for i in 0..<3 {
            let kr = NSRect(x: keyX, y: startY + CGFloat(i) * (keyH + keyGap), width: keyW, height: keyH)
            let kp = NSBezierPath(roundedRect: kr, xRadius: 2.0, yRadius: 2.0)
            if i == 0 {
                NSGradient(starting: DS.keyOrangeTop, ending: DS.keyOrangeBottom)?.draw(in: kp, angle: 90)
            } else {
                NSGradient(starting: DS.keyIvoryTop, ending: DS.keyIvoryBottom)?.draw(in: kp, angle: 90)
            }
        }

        let dialD = rect.width * 0.42
        let dialRect = NSRect(
            x: rect.maxX - dialD - rect.width * 0.12,
            y: rect.midY - dialD / 2,
            width: dialD,
            height: dialD
        )
        let dial = NSBezierPath(ovalIn: dialRect)
        NSGradient(
            starting: NSColor(calibratedWhite: 0.92, alpha: 1),
            ending: NSColor(calibratedWhite: 0.56, alpha: 1)
        )?.draw(in: dial, angle: 45)
        NSColor.black.withAlphaComponent(0.35).setStroke()
        dial.lineWidth = 0.6
        dial.stroke()

        let notch = NSBezierPath()
        let cx = dialRect.midX
        let cy = dialRect.midY
        let r = dialD / 2
        let angle = -CGFloat.pi / 4
        notch.move(to: NSPoint(x: cx + cos(angle) * r * 0.35, y: cy + sin(angle) * r * 0.35))
        notch.line(to: NSPoint(x: cx + cos(angle) * r * 0.78, y: cy + sin(angle) * r * 0.78))
        notch.lineWidth = 1.4
        notch.lineCapStyle = .round
        NSColor(calibratedWhite: 0.16, alpha: 0.85).setStroke()
        notch.stroke()
    }
}

final class MiniControlBadge: NSView {
    override var isFlipped: Bool { true }
    var control: InputControl = .topButton { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        switch control {
        case .topButton, .middleButton, .bottomButton:
            let orange = control == .topButton
            let outer = bounds.insetBy(dx: 0.5, dy: 0.5)
            let lip = NSBezierPath(roundedRect: outer, xRadius: 4.5, yRadius: 4.5)
            (orange ? DS.keyOrangeLip : DS.keyIvoryLip).setFill()
            lip.fill()

            let faceRect = NSRect(x: outer.minX, y: outer.minY, width: outer.width, height: outer.height - 1.5)
            let face = NSBezierPath(roundedRect: faceRect, xRadius: 4, yRadius: 4)
            NSGradient(
                starting: orange ? DS.keyOrangeTop : DS.keyIvoryTop,
                ending: orange ? DS.keyOrangeBottom : DS.keyIvoryBottom
            )?.draw(in: face, angle: 90)
            NSColor.black.withAlphaComponent(0.16).setStroke()
            lip.lineWidth = 0.6
            lip.stroke()

            let attr: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 9.5, weight: .semibold),
                .foregroundColor: orange ? DS.keyOrangeText : DS.keyIvoryText
            ]
            let s = NSAttributedString(string: control.displayLabel, attributes: attr)
            let sz = s.size()
            s.draw(at: NSPoint(x: round((bounds.width - sz.width) / 2), y: round((faceRect.height - sz.height) / 2)))

        case .knobPress:
            let d = min(bounds.width, bounds.height) - 2
            let circle = NSRect(x: (bounds.width - d) / 2, y: (bounds.height - d) / 2, width: d, height: d)
            let face = NSBezierPath(ovalIn: circle)
            NSGradient(
                starting: NSColor(calibratedWhite: 0.93, alpha: 1),
                ending: NSColor(calibratedWhite: 0.58, alpha: 1)
            )?.draw(in: face, angle: 50)
            NSColor.black.withAlphaComponent(0.28).setStroke()
            face.lineWidth = 0.7
            face.stroke()

            let dot = NSBezierPath(ovalIn: NSRect(x: circle.midX - 2, y: circle.midY - 2, width: 4, height: 4))
            NSColor(calibratedWhite: 0.22, alpha: 0.9).setFill()
            dot.fill()

        case .knobLeft, .knobRight:
            let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
            let pill = NSBezierPath(roundedRect: rect, xRadius: 5, yRadius: 5)
            DS.well.setFill()
            pill.fill()
            DS.wellStroke.setStroke()
            pill.lineWidth = 0.75
            pill.stroke()

            let name = control == .knobLeft ? "arrow.counterclockwise" : "arrow.clockwise"
            if let img = DS.symbolImage(name, pointSize: 10.5, weight: .semibold) {
                let tinted = img.copy() as! NSImage
                tinted.isTemplate = true
                let sz = NSSize(width: 12, height: 12)
                let drawRect = NSRect(
                    x: round((bounds.width - sz.width) / 2),
                    y: round((bounds.height - sz.height) / 2),
                    width: sz.width,
                    height: sz.height
                )
                NSColor.secondaryLabelColor.set()
                tinted.draw(in: drawRect)
            }
        }
    }
}
