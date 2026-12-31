import AppKit
import VibeKeyCore
import VibeKeyElementsUI
import XCTest

final class PopoverContinuityTests: XCTestCase {
    @MainActor
    private func makePanel() -> VibeKeyPopoverViewController {
        _ = NSApplication.shared
        return VibeKeyPopoverViewController(
            config: VibeKeyConfiguration(),
            snapshot: .init(isConnected: true, isDeviceOn: true),
            permissionCenter: .init(statusProvider: { _ in .granted }, requestHandler: { _ in }, settingsOpener: { _ in }),
            observeApplicationActivation: false
        )
    }

    @MainActor
    func testPreviewSurvivesWakeAndTabChangesUntilDismissed() async {
        let panel = makePanel()
        let connected = panel.currentSnapshot
        _ = panel.view
        panel.setTesting(true)
        panel.updateState(config: panel.config, snapshot: connected, isPowerSaving: true)
        XCTAssertTrue(panel.isTesting)
        panel.updateState(config: panel.config, snapshot: .init())
        panel.updateState(config: panel.config, snapshot: connected, isPowerSaving: false)
        XCTAssertTrue(panel.isTesting)
        panel.selectTab(.device)
        XCTAssertTrue(panel.isTesting)
        panel.selectTab(.settings)
        panel.selectTab(.controls)
        XCTAssertTrue(panel.isTesting)
        panel.viewWillDisappear()
        XCTAssertFalse(panel.isTesting)
    }

    @MainActor
    func testBatteryUpdatePreservesActiveCaptureAndNextShortcut() async throws {
        let panel = makePanel()
        let host = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        host.contentView = panel.view
        host.setContentSize(panel.preferredContentSize)
        panel.openInlineEditor(for: MappingSlot(control: .middleButton, long: true), command: false)
        let recorder = try XCTUnwrap(host.firstResponder as? ShortcutRecorderField)
        XCTAssertTrue(recorder.isRecording)

        var snapshot = panel.currentSnapshot
        snapshot.battery = .init(percent: 81, voltageMillivolts: 4000, isCharging: false)
        panel.updateState(config: panel.config, snapshot: snapshot)
        XCTAssertTrue(host.firstResponder === recorder)
        XCTAssertTrue(recorder.isRecording)
        recorder.handleKeyDown(keyCode: 0x30, flags: [.maskControl, .maskShift])
        XCTAssertEqual(recorder.recordedAction, .keySequence(keys: ["control", "shift", "tab"]))
        panel.closeInlineEditor()
        XCTAssertFalse(recorder.isRecording)
    }
}
