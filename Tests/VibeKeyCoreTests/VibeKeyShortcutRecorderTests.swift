import CoreGraphics
import XCTest
@testable import VibeKeyCore

final class VibeKeyShortcutRecorderTests: XCTestCase {
    func testKeyCodeNameRoundTrip() {
        let cases: [(CGKeyCode, String)] = [
            (0x24, "return"),
            (0x33, "delete"),
            (0x35, "escape"),
            (0x7B, "left"),
            (111, "f12"),
            (18, "1")
        ]

        for (code, name) in cases {
            XCTAssertEqual(VibeKeyKeyMap.name(for: code), name)
            XCTAssertEqual(VibeKeyKeyMap.virtualKey(for: name), code)
        }
    }

    func testRecordModifierCombination() throws {
        var recorder = ShortcutRecordingBuffer()
        recorder.update(flags: [.maskCommand])
        XCTAssertEqual(recorder.partialDisplay, "⌘")

        let shortcut = try XCTUnwrap(recorder.record(keyCode: 0x33, flags: [.maskCommand]))
        XCTAssertEqual(shortcut.keys, ["command", "delete"])
        XCTAssertEqual(shortcut.display, "⌘⌫")
        XCTAssertEqual(shortcut.actionConfig, .keySequence(keys: ["command", "delete"]))
    }

    func testModifierOrderIsCanonical() throws {
        var recorder = ShortcutRecordingBuffer()
        let flags: CGEventFlags = [.maskCommand, .maskShift, .maskControl, .maskAlternate]
        let shortcut = try XCTUnwrap(recorder.record(keyCode: 0x00, flags: flags))

        XCTAssertEqual(shortcut.keys, ["control", "option", "shift", "command", "a"])
        XCTAssertEqual(shortcut.display, "⌃⌥⇧⌘A")
    }

    func testRecordFnOnlyWhenReleasedWithoutTarget() throws {
        var recorder = ShortcutRecordingBuffer()
        recorder.update(flags: [.maskSecondaryFn])
        XCTAssertEqual(recorder.partialDisplay, "Fn")

        let shortcut = try XCTUnwrap(recorder.recordModifierChange(flags: []))
        XCTAssertEqual(shortcut, .init(keys: ["fn"]))
        XCTAssertEqual(shortcut.display, "Fn")
    }

    func testFnWithFunctionKeyDoesNotBecomeFnOnly() throws {
        var recorder = ShortcutRecordingBuffer()
        recorder.update(flags: [.maskSecondaryFn])

        let shortcut = try XCTUnwrap(recorder.record(keyCode: 111, flags: [.maskSecondaryFn]))
        XCTAssertEqual(shortcut.keys, ["fn", "f12"])
    }

    func testUnknownTargetDoesNotProduceShortcut() {
        var recorder = ShortcutRecordingBuffer()
        recorder.update(flags: [.maskCommand])

        XCTAssertNil(recorder.record(keyCode: 999, flags: [.maskCommand]))
        XCTAssertEqual(recorder.partialDisplay, "⌘")
    }

    func testNonShortcutFlagsAreIgnored() throws {
        var recorder = ShortcutRecordingBuffer()
        let capsLock = CGEventFlags(rawValue: 1 << 16)
        recorder.update(flags: [.maskCommand, capsLock])

        XCTAssertEqual(recorder.partialDisplay, "⌘")
        let shortcut = try XCTUnwrap(recorder.record(keyCode: 0x00, flags: [.maskCommand, capsLock]))
        XCTAssertEqual(shortcut.keys, ["command", "a"])
    }

    func testControlTabAndModifiedEscapeAndExtendedKeysRecordCleanly() throws {
        var recorder = ShortcutRecordingBuffer()

        let ctrlTab = try XCTUnwrap(recorder.record(keyCode: 0x30, flags: [.maskControl]))
        XCTAssertEqual(ctrlTab.keys, ["control", "tab"])
        XCTAssertEqual(ctrlTab.display, "⌃⇥")
        XCTAssertEqual(try ActionConfigTextCodec.parse(ActionConfigTextCodec.encode(ctrlTab.actionConfig)), ctrlTab.actionConfig)

        let ctrlShiftTab = try XCTUnwrap(recorder.record(keyCode: 0x30, flags: [.maskControl, .maskShift]))
        XCTAssertEqual(ctrlShiftTab.keys, ["control", "shift", "tab"])
        XCTAssertEqual(ctrlShiftTab.display, "⌃⇧⇥")

        let cmdEsc = try XCTUnwrap(recorder.record(keyCode: 0x35, flags: [.maskCommand]))
        XCTAssertEqual(cmdEsc.keys, ["command", "escape"])
        XCTAssertEqual(cmdEsc.display, "⌘⎋")

        let f16 = try XCTUnwrap(recorder.record(keyCode: 106, flags: [.maskSecondaryFn]))
        XCTAssertEqual(f16.keys, ["f16"])
        XCTAssertEqual(VibeKeyKeyMap.virtualKey(for: "f16"), 106)

        let numEnter = try XCTUnwrap(recorder.record(keyCode: 76, flags: [.maskCommand]))
        XCTAssertEqual(numEnter.keys, ["command", "keypadenter"])
        XCTAssertEqual(numEnter.display, "⌘Num ⏎")
        XCTAssertEqual(VibeKeyKeyMap.virtualKey(for: "keypadenter"), 76)
    }

    func testImplicitSecondaryFnOnArrowsAndFunctionKeysIsStrippedUnlessExplicitlyHeld() throws {
        var recorder = ShortcutRecordingBuffer()
        recorder.update(flags: [.maskControl])
        let ctrlLeft = try XCTUnwrap(recorder.record(keyCode: 0x7B, flags: [.maskControl, .maskSecondaryFn]))
        XCTAssertEqual(ctrlLeft.keys, ["control", "left"])
        XCTAssertEqual(ctrlLeft.display, "⌃←")

        var fnKeyRecorder = ShortcutRecordingBuffer()
        let f5 = try XCTUnwrap(fnKeyRecorder.record(keyCode: 96, flags: [.maskSecondaryFn]))
        XCTAssertEqual(f5.keys, ["f5"])
        XCTAssertEqual(f5.display, "F5")
    }
}
