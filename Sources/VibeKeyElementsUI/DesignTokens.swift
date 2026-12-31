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

private final class AU05AssetBundleAnchor {}

@MainActor
public enum AU05HardwareAsset {
    public static let resourceName = "AU05MoonlightSilver"
    public static let aspectRatioHeightOverWidth: CGFloat = 1609.0 / 436.0
    public static var overrideImageURL: URL? {
        didSet { cachedImage = nil; didResolve = false }
    }

    private static var didResolve = false
    private static var cachedImage: NSImage?

    public static var isUsingOfficialPhoto: Bool {
        moonlightSilverImage() != nil
    }

    public static func moonlightSilverImage() -> NSImage? {
        if didResolve { return cachedImage }
        didResolve = true
        cachedImage = loadImage()
        return cachedImage
    }

    private static func loadImage() -> NSImage? {
        if let override = overrideImageURL, let img = NSImage(contentsOf: override) {
            return img
        }

        // 1. Direct lookup in main bundle (VibeKey Elements.app/Contents/Resources/)
        if let url = Bundle.main.url(forResource: resourceName, withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            return img
        }

        // 2. Check SwiftPM resource bundle in safe candidate locations without triggering
        // Bundle.module fatalError if running from a standalone binary.
        let bundleName = "VibeKeyElements_VibeKeyElementsUI.bundle"
        var candidates: [URL] = []
        if let resURL = Bundle.main.resourceURL {
            candidates.append(resURL.appendingPathComponent(bundleName))
        }
        candidates.append(Bundle.main.bundleURL.appendingPathComponent(bundleName))
        if let execDir = Bundle.main.executableURL?.deletingLastPathComponent() {
            candidates.append(execDir.appendingPathComponent(bundleName))
        }
        candidates.append(Bundle(for: AU05AssetBundleAnchor.self).bundleURL.appendingPathComponent(bundleName))

        for bundleURL in candidates {
            if let subBundle = Bundle(url: bundleURL),
               let url = subBundle.url(forResource: resourceName, withExtension: "png"),
               let img = NSImage(contentsOf: url) {
                return img
            }
        }

        for bundle in Bundle.allBundles + Bundle.allFrameworks {
            if let url = bundle.url(forResource: resourceName, withExtension: "png"),
               let img = NSImage(contentsOf: url) {
                return img
            }
        }

        return nil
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
        static let stage: CGFloat = 10
        static let tray: CGFloat = 9
        static let tile: CGFloat = 8
        static let control: CGFloat = 7
        static let keycap: CGFloat = 5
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

    static let stageWell = adaptive(
        light: NSColor(calibratedRed: 0.902, green: 0.912, blue: 0.932, alpha: 1),
        dark: NSColor(calibratedRed: 0.108, green: 0.113, blue: 0.126, alpha: 1)
    )

    static let stageWellStroke = adaptive(
        light: NSColor.black.withAlphaComponent(0.08),
        dark: NSColor.white.withAlphaComponent(0.08)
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

    // Authentic Ulanzi AU05 Moonlight Silver anodized aluminum & backlit white key tones
    static let silverBodyTop = NSColor(calibratedRed: 0.89, green: 0.90, blue: 0.91, alpha: 1)
    static let silverBodyBottom = NSColor(calibratedRed: 0.79, green: 0.80, blue: 0.82, alpha: 1)
    static let keyWhiteTop = NSColor(calibratedRed: 0.98, green: 0.98, blue: 0.97, alpha: 1)
    static let keyWhiteBottom = NSColor(calibratedRed: 0.91, green: 0.91, blue: 0.90, alpha: 1)
    static let keyWhiteInk = NSColor(calibratedRed: 0.26, green: 0.27, blue: 0.30, alpha: 1)
    static let warmHalo = NSColor(calibratedRed: 0.98, green: 0.89, blue: 0.70, alpha: 0.85)
    static let badgeBackdropTop = NSColor(calibratedRed: 0.20, green: 0.21, blue: 0.24, alpha: 1)
    static let badgeBackdropBottom = NSColor(calibratedRed: 0.13, green: 0.14, blue: 0.16, alpha: 1)

    static func hardwareSymbolName(for control: InputControl) -> String {
        switch control {
        case .topButton: return "mic"
        case .middleButton: return "checkmark.circle"
        case .bottomButton: return "xmark.circle"
        case .knobPress: return "dial.medium"
        case .knobLeft: return "arrow.counterclockwise"
        case .knobRight: return "arrow.clockwise"
        }
    }

    static func symbolImage(
        _ name: String,
        pointSize: CGFloat = 13,
        weight: NSFont.Weight = .medium
    ) -> NSImage? {
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
    }

    static func drawTintedSymbol(
        _ name: String,
        in rect: NSRect,
        pointSize: CGFloat,
        weight: NSFont.Weight = .medium,
        color: NSColor,
        appearance: NSAppearance?
    ) {
        guard let img = symbolImage(name, pointSize: pointSize, weight: weight) else { return }
        var resolved = color
        appearance?.performAsCurrentDrawingAppearance {
            resolved = color.usingColorSpace(.deviceRGB) ?? color
        }
        let tinted = NSImage(size: img.size)
        tinted.lockFocus()
        let r = NSRect(origin: .zero, size: img.size)
        img.draw(in: r)
        resolved.set()
        r.fill(using: .sourceIn)
        tinted.unlockFocus()
        let scale = min(rect.width / max(1, img.size.width), rect.height / max(1, img.size.height), 1.0)
        let w = img.size.width * scale
        let h = img.size.height * scale
        tinted.draw(in: NSRect(
            x: round(rect.midX - w / 2),
            y: round(rect.midY - h / 2),
            width: w,
            height: h
        ))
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
            switch action {
            case let .shellCommand(cmd):
                let trimmed = cmd.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? strings[.shellAction] : "$ " + trimmed
            case let .keySequence(keys):
                name = RecordedShortcut(keys: keys).display
            case .mouseWheel:
                name = ActionConfigTextCodec.encode(action).replacingOccurrences(of: " ", with: "")
            }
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

/// Faithful miniature badge depicting the slim vertical Ulanzi AU05 Moonlight Silver bar.
final class AU05AppBadgeView: NSView {
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
        let radius = rect.width * 0.24
        let body = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        NSGradient(starting: DS.badgeBackdropTop, ending: DS.badgeBackdropBottom)?.draw(in: body, angle: 90)
        NSColor.white.withAlphaComponent(0.14).setStroke()
        body.lineWidth = 0.75
        body.stroke()

        // Slim vertical Moonlight Silver bar centered inside squircle
        let barH = rect.height * 0.80
        let barW = max(7, round(barH / 3.45))
        let barRect = NSRect(
            x: round(rect.midX - barW / 2),
            y: round(rect.midY - barH / 2),
            width: barW,
            height: barH
        )
        let barPath = NSBezierPath(roundedRect: barRect, xRadius: 2.0, yRadius: 2.0)
        NSGradient(starting: DS.silverBodyTop, ending: DS.silverBodyBottom)?.draw(in: barPath, angle: 90)

        // Subtle warm backlit dial circle in upper section
        let dialD = barW * 0.78
        let dialRect = NSRect(
            x: barRect.midX - dialD / 2,
            y: barRect.minY + barH * 0.20,
            width: dialD,
            height: dialD
        )
        let halo = NSBezierPath(ovalIn: dialRect.insetBy(dx: -0.7, dy: -0.7))
        DS.warmHalo.withAlphaComponent(0.7).setFill()
        halo.fill()
        let dial = NSBezierPath(ovalIn: dialRect)
        NSColor(calibratedWhite: 0.90, alpha: 1).setFill()
        dial.fill()
        NSColor.black.withAlphaComponent(0.18).setStroke()
        dial.lineWidth = 0.5
        dial.stroke()

        // 3 vertical backlit white square keys in lower section
        let keySize = barW * 0.56
        let keyX = barRect.midX - keySize / 2
        let keyYs: [CGFloat] = [0.47, 0.635, 0.80]
        for ny in keyYs {
            let kr = NSRect(x: keyX, y: barRect.minY + barH * ny, width: keySize, height: keySize)
            let kp = NSBezierPath(roundedRect: kr, xRadius: 0.9, yRadius: 0.9)
            DS.keyWhiteTop.setFill()
            kp.fill()
            DS.warmHalo.withAlphaComponent(0.65).setStroke()
            kp.lineWidth = 0.45
            kp.stroke()
        }
    }
}

/// Hardware-faithful miniature badge for the Inspector header and control callouts.
final class MiniControlBadge: NSView {
    override var isFlipped: Bool { true }
    var control: InputControl = .topButton { didSet { needsDisplay = true } }

    override func draw(_ dirtyRect: NSRect) {
        switch control {
        case .topButton, .middleButton, .bottomButton:
            let outer = bounds.insetBy(dx: 0.5, dy: 0.5)
            let cap = NSBezierPath(roundedRect: outer, xRadius: 5, yRadius: 5)
            NSGradient(starting: DS.keyWhiteTop, ending: DS.keyWhiteBottom)?.draw(in: cap, angle: 90)
            NSColor.black.withAlphaComponent(0.18).setStroke()
            cap.lineWidth = 0.75
            cap.stroke()

            // Concave circular inner dish matching real AU05 keycaps
            let dishD = min(outer.width, outer.height) - 4.5
            let dish = NSBezierPath(ovalIn: NSRect(
                x: outer.midX - dishD / 2,
                y: outer.midY - dishD / 2,
                width: dishD,
                height: dishD
            ))
            NSColor.black.withAlphaComponent(0.05).setStroke()
            dish.lineWidth = 0.6
            dish.stroke()

            let symName = DS.hardwareSymbolName(for: control)
            DS.drawTintedSymbol(
                symName,
                in: outer.insetBy(dx: 4, dy: 4),
                pointSize: 10.5,
                weight: .semibold,
                color: DS.keyWhiteInk,
                appearance: effectiveAppearance
            )

        case .knobPress:
            let d = min(bounds.width, bounds.height) - 2
            let circle = NSRect(x: (bounds.width - d) / 2, y: (bounds.height - d) / 2, width: d, height: d)
            let halo = NSBezierPath(ovalIn: circle.insetBy(dx: -0.75, dy: -0.75))
            DS.warmHalo.withAlphaComponent(0.55).setStroke()
            halo.lineWidth = 1.2
            halo.stroke()

            let face = NSBezierPath(ovalIn: circle)
            NSGradient(starting: DS.silverBodyTop, ending: DS.silverBodyBottom)?.draw(in: face, angle: 55)
            NSColor.black.withAlphaComponent(0.24).setStroke()
            face.lineWidth = 0.7
            face.stroke()

            // 4 signature diagonal ticks of the AU05 dial
            let cx = circle.midX, cy = circle.midY, r = d / 2
            for deg in [45.0, 135.0, 225.0, 315.0] {
                let rad = CGFloat(deg * .pi / 180.0)
                let tick = NSBezierPath()
                tick.move(to: NSPoint(x: cx + cos(rad) * r * 0.56, y: cy + sin(rad) * r * 0.56))
                tick.line(to: NSPoint(x: cx + cos(rad) * r * 0.80, y: cy + sin(rad) * r * 0.80))
                tick.lineWidth = 0.9
                tick.lineCapStyle = .round
                NSColor(calibratedWhite: 0.30, alpha: 0.75).setStroke()
                tick.stroke()
            }

        case .knobLeft, .knobRight:
            let rect = bounds.insetBy(dx: 0.5, dy: 0.5)
            let pill = NSBezierPath(roundedRect: rect, xRadius: 5, yRadius: 5)
            DS.well.setFill()
            pill.fill()
            DS.wellStroke.setStroke()
            pill.lineWidth = 0.75
            pill.stroke()

            DS.drawTintedSymbol(
                DS.hardwareSymbolName(for: control),
                in: rect.insetBy(dx: 3.5, dy: 3.5),
                pointSize: 10.5,
                weight: .semibold,
                color: .secondaryLabelColor,
                appearance: effectiveAppearance
            )
        }
    }
}
