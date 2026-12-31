import CoreGraphics
import Foundation

public struct RecordedShortcut: Equatable, Sendable {
    public let keys: [String]

    public init(keys: [String]) {
        self.keys = keys
    }

    public var actionConfig: ActionConfig {
        .keySequence(keys: keys)
    }

    public var display: String {
        let symbols = [
            "⌃": "control", "⌥": "option", "⇧": "shift",
            "⌘": "command", "Fn": "fn"
        ]
        let modifiers = keys.dropLast().compactMap { key in
            symbols.first(where: { $0.value == key.lowercased() })?.key
        }
        return (modifiers + [Self.targetDisplay(keys.last ?? "")]).joined()
    }

    static func targetDisplay(_ name: String) -> String {
        switch name.lowercased() {
        case "return", "enter": return "⏎"
        case "delete", "backspace": return "⌫"
        case "forwarddelete": return "⌦"
        case "escape", "esc": return "⎋"
        case "tab": return "⇥"
        case "space": return "Space"
        case "up": return "↑"
        case "down": return "↓"
        case "left": return "←"
        case "right": return "→"
        case "home": return "↖"
        case "end": return "↘"
        case "pageup": return "⇞"
        case "pagedown": return "⇟"
        case "fn": return "Fn"
        case "control": return "⌃"
        case "option": return "⌥"
        case "shift": return "⇧"
        case "command": return "⌘"
        case "section": return "§"
        case "keypadenter": return "Num ⏎"
        case "keypadclear": return "Num Clear"
        case "keypaddecimal": return "Num ."
        case "keypadmultiply": return "Num *"
        case "keypadplus": return "Num +"
        case "keypaddivide": return "Num /"
        case "keypadminus": return "Num -"
        case "keypadequals": return "Num ="
        default:
            if name.lowercased().hasPrefix("keypad") {
                return "Num " + name.dropFirst(6).uppercased()
            }
            return name.uppercased()
        }
    }
}

public struct ShortcutRecordingBuffer: Sendable {
    private static let modifierOrder = ["control", "option", "shift", "command", "fn"]
    public let allowStandaloneModifier: Bool
    private(set) var modifiers: Set<String> = []

    public init(allowStandaloneModifier: Bool = false) {
        self.allowStandaloneModifier = allowStandaloneModifier
    }

    public var partialDisplay: String {
        Self.modifierOrder
            .filter { modifiers.contains($0) }
            .map { $0 == "fn" ? "Fn" : Self.modifierDisplay($0) }
            .joined()
    }

    private static func modifierDisplay(_ name: String) -> String {
        switch name {
        case "control": return "⌃"
        case "option": return "⌥"
        case "shift": return "⇧"
        case "command": return "⌘"
        default: return "Fn"
        }
    }

    public mutating func update(flags: CGEventFlags) {
        modifiers = Self.modifiers(from: flags)
    }

    @discardableResult
    public mutating func recordModifierChange(flags: CGEventFlags) -> RecordedShortcut? {
        let next = Self.modifiers(from: flags)
        if modifiers.count == 1, next.isEmpty, let onlyModifier = modifiers.first {
            if onlyModifier == "fn" || allowStandaloneModifier {
                modifiers = []
                return RecordedShortcut(keys: [onlyModifier])
            }
        }
        modifiers = next
        return nil
    }

    @discardableResult
    public mutating func record(keyCode: CGKeyCode, flags: CGEventFlags) -> RecordedShortcut? {
        let hadExplicitFn = modifiers.contains("fn")
        var resolved = Self.modifiers(from: flags)
        // macOS implicitly sets maskSecondaryFn on arrows, navigation keys, and F-keys even when Fn is not held.
        if Self.setsImplicitSecondaryFn(keyCode), !hadExplicitFn {
            resolved.remove("fn")
        }
        modifiers = resolved
        guard let target = VibeKeyKeyMap.name(for: keyCode) else { return nil }

        let keys = Self.modifierOrder.filter { modifiers.contains($0) } + [target]
        return RecordedShortcut(keys: keys)
    }

    public static func setsImplicitSecondaryFn(_ keyCode: CGKeyCode) -> Bool {
        switch keyCode {
        case 0x73, 0x74, 0x75, 0x77, 0x79, 0x7B, 0x7C, 0x7D, 0x7E,
             122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111,
             105, 107, 113, 106, 64, 79, 80, 90:
            return true
        default:
            return false
        }
    }

    public static func modifiers(from flags: CGEventFlags) -> Set<String> {
        var result: Set<String> = []
        if flags.contains(.maskControl) { result.insert("control") }
        if flags.contains(.maskAlternate) { result.insert("option") }
        if flags.contains(.maskShift) { result.insert("shift") }
        if flags.contains(.maskCommand) { result.insert("command") }
        if flags.contains(.maskSecondaryFn) { result.insert("fn") }
        return result
    }
}

extension VibeKeyKeyMap {
    public static func name(for virtualKey: CGKeyCode) -> String? {
        switch virtualKey {
        case 0x24: return "return"
        case 0x33: return "delete"
        case 0x75: return "forwarddelete"
        case 0x35: return "escape"
        case 0x30: return "tab"
        case 0x31: return "space"
        case 0x7E: return "up"
        case 0x7D: return "down"
        case 0x7B: return "left"
        case 0x7C: return "right"
        case 0x73: return "home"
        case 0x77: return "end"
        case 0x74: return "pageup"
        case 0x79: return "pagedown"
        case 0x3F: return "fn"
        case 122: return "f1"
        case 120: return "f2"
        case 99: return "f3"
        case 118: return "f4"
        case 96: return "f5"
        case 97: return "f6"
        case 98: return "f7"
        case 100: return "f8"
        case 101: return "f9"
        case 109: return "f10"
        case 103: return "f11"
        case 111: return "f12"
        case 105: return "f13"
        case 107: return "f14"
        case 113: return "f15"
        case 106: return "f16"
        case 64: return "f17"
        case 79: return "f18"
        case 80: return "f19"
        case 90: return "f20"
        case 82: return "keypad0"
        case 83: return "keypad1"
        case 84: return "keypad2"
        case 85: return "keypad3"
        case 86: return "keypad4"
        case 87: return "keypad5"
        case 88: return "keypad6"
        case 89: return "keypad7"
        case 91: return "keypad8"
        case 92: return "keypad9"
        case 65: return "keypaddecimal"
        case 67: return "keypadmultiply"
        case 69: return "keypadplus"
        case 71: return "keypadclear"
        case 75: return "keypaddivide"
        case 76: return "keypadenter"
        case 78: return "keypadminus"
        case 81: return "keypadequals"
        case 10: return "section"
        case 29: return "0"
        case 18: return "1"
        case 19: return "2"
        case 20: return "3"
        case 21: return "4"
        case 23: return "5"
        case 22: return "6"
        case 26: return "7"
        case 28: return "8"
        case 25: return "9"
        case 0x00: return "a"
        case 0x0B: return "b"
        case 0x08: return "c"
        case 0x02: return "d"
        case 0x0E: return "e"
        case 0x03: return "f"
        case 0x05: return "g"
        case 0x04: return "h"
        case 0x22: return "i"
        case 0x26: return "j"
        case 0x28: return "k"
        case 0x25: return "l"
        case 0x2E: return "m"
        case 0x2D: return "n"
        case 0x1F: return "o"
        case 0x23: return "p"
        case 0x0C: return "q"
        case 0x0F: return "r"
        case 0x01: return "s"
        case 0x11: return "t"
        case 0x20: return "u"
        case 0x09: return "v"
        case 0x0D: return "w"
        case 0x07: return "x"
        case 0x10: return "y"
        case 0x06: return "z"
        case 27: return "-"
        case 24: return "="
        case 33: return "["
        case 30: return "]"
        case 41: return ";"
        case 39: return "'"
        case 43: return ","
        case 47: return "."
        case 44: return "/"
        case 42: return "\\"
        case 50: return "`"
        default: return nil
        }
    }
}
