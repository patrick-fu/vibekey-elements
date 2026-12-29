import Foundation

public enum DeviceSetting: Equatable, Sendable {
    case microphone(Bool)
    case noiseReduction(UInt8)
    case led(LEDMode)
    case standby(UInt32)
    case sleep(UInt32)
    case reset
    case reboot

    func reports() throws -> [[UInt8]] {
        typealias Packet = VibeKeyPacketBuilder
        switch self {
        case .microphone(let enabled): return [try Packet.setMicrophoneEnableReport(enabled: enabled)]
        case .noiseReduction(let level): return [try Packet.setNoiseReductionReport(level: level)]
        case .led(.auto): return [try Packet.resetLEDReport()]
        case .led(let mode): return [try Packet.setLEDReport(channel: 0, mode: mode, brightness: 100)]
        case .standby(let seconds): return [try Packet.setStandbyTimeoutReport(seconds: seconds)]
        case .sleep(let seconds): return [try Packet.setSleepTimeoutReport(seconds: seconds)]
        case .reboot: return [try Packet.rebootReport()]
        case .reset:
            return try [
                Packet.setHooksModeReport(enabled: false),
                Packet.setAudioButtonSystemModeReport(enabled: false),
                Packet.resetLEDReport(),
                Packet.setNoiseReductionReport(level: 0),
                Packet.setMicrophoneEnableReport(enabled: true),
                Packet.setStandbyTimeoutReport(seconds: 300),
                Packet.setSleepTimeoutReport(seconds: 3600),
                Packet.softwareOnlineReport(true),
                Packet.heartbeatReport()
            ]
        }
    }

    func invalidateReadback(in snapshot: inout VibeKeyDeviceInfoSnapshot) {
        switch self {
        case .microphone: snapshot.micEnabled = nil
        case .noiseReduction: snapshot.micNoiseReduction = nil
        case .standby: snapshot.standbyTimeSeconds = nil
        case .sleep: snapshot.sleepTimeSeconds = nil
        case .reset:
            snapshot.micEnabled = nil
            snapshot.micNoiseReduction = nil
            snapshot.standbyTimeSeconds = nil
            snapshot.sleepTimeSeconds = nil
        case .reboot, .led: break
        }
    }

    public func confirmed(by snapshot: VibeKeyDeviceInfoSnapshot) -> Bool {
        switch self {
        case .microphone(let value): return snapshot.micEnabled == value
        case .noiseReduction(let value): return snapshot.micNoiseReduction == value
        case .standby(let value): return snapshot.standbyTimeSeconds == value
        case .sleep(let value): return snapshot.sleepTimeSeconds == value
        case .reset:
            return snapshot.micEnabled == true && snapshot.micNoiseReduction == 0
                && snapshot.standbyTimeSeconds == 300 && snapshot.sleepTimeSeconds == 3600
        case .led, .reboot: return true
        }
    }

    public func apply(to config: inout VibeKeyConfiguration) {
        switch self {
        case .microphone(let value): config.micEnabled = value
        case .noiseReduction(let value): config.micNoiseReduction = value
        case .led(let value): config.ledMode = value
        case .standby(let value): config.standbySeconds = value
        case .sleep(let value): config.sleepSeconds = value
        case .reset: config = config.resettingHardwareSettingsToDefaults()
        case .reboot: break
        }
    }
}
