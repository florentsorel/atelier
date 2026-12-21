import CoreAudio
import Foundation

/// A Core Audio device that can record.
///
/// Push-to-talk prefers the Mac's built-in microphone: opening the microphone of a Bluetooth
/// headset switches the headset to its call profile, which takes about three seconds and lowers
/// the audio to telephone quality. The built-in microphone leaves the headset as it is.
nonisolated struct AudioInputDevice: Equatable, Sendable {
    let id: AudioDeviceID
    let name: String

    /// The input chosen in System Settings › Sound.
    static var systemDefault: AudioInputDevice? {
        var id = AudioDeviceID(kAudioObjectUnknown)
        guard read(kAudioHardwarePropertyDefaultInputDevice, of: AudioObjectID(kAudioObjectSystemObject), into: &id), id != kAudioObjectUnknown else {
            return nil
        }
        return AudioInputDevice(id: id)
    }

    /// The Mac's own microphone, if it has one.
    static var builtIn: AudioInputDevice? {
        allDeviceIDs()
            .filter { transportType(of: $0) == kAudioDeviceTransportTypeBuiltIn && hasInput($0) }
            .first
            .map(AudioInputDevice.init(id:))
    }

    private init(id: AudioDeviceID) {
        self.id = id
        var name: Unmanaged<CFString>?
        let found = Self.read(kAudioObjectPropertyName, of: id, into: &name)
        self.name = found ? (name?.takeRetainedValue() as String? ?? "?") : "?"
    }

    private static func allDeviceIDs() -> [AudioDeviceID] {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size) == noErr else { return [] }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &ids) == noErr else { return [] }
        return ids
    }

    private static func transportType(of id: AudioDeviceID) -> UInt32? {
        var type: UInt32 = 0
        return read(kAudioDevicePropertyTransportType, of: id, into: &type) ? type : nil
    }

    private static func hasInput(_ id: AudioDeviceID) -> Bool {
        var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreams, mScope: kAudioObjectPropertyScopeInput, mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(id, &address, 0, nil, &size) == noErr && size > 0
    }

    private static func read<Value: BitwiseCopyable>(_ selector: AudioObjectPropertySelector, of id: AudioObjectID, into value: inout Value) -> Bool {
        var address = AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size = UInt32(MemoryLayout<Value>.size)
        return AudioObjectGetPropertyData(id, &address, 0, nil, &size, &value) == noErr
    }
}
