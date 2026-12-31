import AppKit
import Carbon.HIToolbox
import CoreGraphics

@MainActor
final class ShortcutCaptureSession {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var symbolicHotKeyToken: UnsafeMutableRawPointer?
    private weak var observedWindow: NSWindow?
    private var observers: [NSObjectProtocol] = []
    private var onKeyDown: ((CGKeyCode, CGEventFlags) -> Void)?
    private var onFlagsChanged: ((CGEventFlags) -> Void)?
    private var onInterrupted: (() -> Void)?

    private(set) var isActive = false
    var isTapActive: Bool { isActive && eventTap != nil }

    deinit {
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let token = symbolicHotKeyToken {
            PopSymbolicHotKeyMode(token)
        }
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    func start(
        window: NSWindow,
        onKeyDown: @escaping (CGKeyCode, CGEventFlags) -> Void,
        onFlagsChanged: @escaping (CGEventFlags) -> Void,
        onInterrupted: @escaping () -> Void
    ) {
        stop()
        // Never install OS-wide hooks when running in an inactive or offscreen test window.
        guard window.isKeyWindow, NSApp.isActive else { return }

        observedWindow = window
        self.onKeyDown = onKeyDown
        self.onFlagsChanged = onFlagsChanged
        self.onInterrupted = onInterrupted
        isActive = true

        symbolicHotKeyToken = PushSymbolicHotKeyMode(OptionBits(kHIHotKeyModeAllDisabled))
        installEventTap()
        installResignObservers(for: window)
    }

    func stop() {
        isActive = false
        onKeyDown = nil
        onFlagsChanged = nil
        onInterrupted = nil
        observedWindow = nil

        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()

        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            runLoopSource = nil
        }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
            eventTap = nil
        }
        if let token = symbolicHotKeyToken {
            PopSymbolicHotKeyMode(token)
            symbolicHotKeyToken = nil
        }
    }

    private func installEventTap() {
        let mask = (CGEventMask(1) << CGEventType.keyDown.rawValue)
            | (CGEventMask(1) << CGEventType.flagsChanged.rawValue)
        let userInfo = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                let session = Unmanaged<ShortcutCaptureSession>.fromOpaque(refcon).takeUnretainedValue()
                return MainActor.assumeIsolated {
                    session.handleTapEvent(type: type, event: event)
                }
            },
            userInfo: userInfo
        ) else {
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        eventTap = tap
        runLoopSource = source
    }

    private func handleTapEvent(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if isActive, let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        guard isActive, let window = observedWindow, window.isKeyWindow, NSApp.isActive else {
            return Unmanaged.passUnretained(event)
        }

        switch type {
        case .flagsChanged:
            onFlagsChanged?(event.flags)
            // Never swallow flagsChanged so macOS modifier key state can never get stuck.
            return Unmanaged.passUnretained(event)
        case .keyDown:
            if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 {
                return nil
            }
            let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
            onKeyDown?(keyCode, event.flags)
            return nil
        default:
            return Unmanaged.passUnretained(event)
        }
    }

    private func installResignObservers(for window: NSWindow) {
        let nc = NotificationCenter.default
        let interrupt: @Sendable (Notification) -> Void = { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isActive else { return }
                let handler = self.onInterrupted
                self.stop()
                handler?()
            }
        }
        observers.append(nc.addObserver(forName: NSWindow.didResignKeyNotification, object: window, queue: .main, using: interrupt))
        observers.append(nc.addObserver(forName: NSApplication.didResignActiveNotification, object: NSApp, queue: .main, using: interrupt))
    }
}
