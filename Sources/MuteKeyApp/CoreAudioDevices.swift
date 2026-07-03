import CoreAudio
import Foundation
import MuteKeyCore

/// Real input device backed by a CoreAudio AudioDeviceID.
final class CoreAudioInputDevice: InputDevice {
    let audioDeviceID: AudioDeviceID
    let id: String
    let name: String
    let supportsHardwareMute: Bool

    init?(audioDeviceID: AudioDeviceID) {
        guard CoreAudioInputDevice.inputChannelCount(of: audioDeviceID) > 0,
              let uid = CoreAudioInputDevice.stringProperty(audioDeviceID, kAudioDevicePropertyDeviceUID)
        else { return nil }
        self.audioDeviceID = audioDeviceID
        self.id = uid
        self.name = CoreAudioInputDevice.stringProperty(audioDeviceID, kAudioObjectPropertyName) ?? uid
        var muteAddress = Self.address(kAudioDevicePropertyMute)
        var settable = DarwinBoolean(false)
        self.supportsHardwareMute = AudioObjectHasProperty(audioDeviceID, &muteAddress)
            && AudioObjectIsPropertySettable(audioDeviceID, &muteAddress, &settable) == noErr
            && settable.boolValue
    }

    var isHardwareMuted: Bool {
        get { readUInt32(kAudioDevicePropertyMute) == 1 }
        set { writeUInt32(kAudioDevicePropertyMute, newValue ? 1 : 0) }
    }

    /// Reads/writes the main element volume, falling back to channels 1 and 2
    /// for devices that only expose per-channel volume.
    var volume: Float {
        get {
            if let v = readFloat(kAudioDevicePropertyVolumeScalar, element: kAudioObjectPropertyElementMain) { return v }
            let channels = [1, 2].compactMap { readFloat(kAudioDevicePropertyVolumeScalar, element: UInt32($0)) }
            return channels.isEmpty ? 0 : channels.reduce(0, +) / Float(channels.count)
        }
        set {
            // Write main and both channels unconditionally; writeFloat itself
            // skips elements the device does not expose or cannot set.
            writeFloat(kAudioDevicePropertyVolumeScalar, newValue, element: kAudioObjectPropertyElementMain)
            for channel in [1, 2] {
                writeFloat(kAudioDevicePropertyVolumeScalar, newValue, element: UInt32(channel))
            }
        }
    }

    // MARK: - CoreAudio plumbing

    static func address(_ selector: AudioObjectPropertySelector,
                        element: UInt32 = kAudioObjectPropertyElementMain) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector,
                                   mScope: kAudioObjectPropertyScopeInput,
                                   mElement: element)
    }

    private func readUInt32(_ selector: AudioObjectPropertySelector) -> UInt32 {
        var address = Self.address(selector)
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        AudioObjectGetPropertyData(audioDeviceID, &address, 0, nil, &size, &value)
        return value
    }

    private func writeUInt32(_ selector: AudioObjectPropertySelector, _ value: UInt32) {
        var address = Self.address(selector)
        var value = value
        AudioObjectSetPropertyData(audioDeviceID, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &value)
    }

    private func readFloat(_ selector: AudioObjectPropertySelector, element: UInt32) -> Float? {
        var address = Self.address(selector, element: element)
        guard AudioObjectHasProperty(audioDeviceID, &address) else { return nil }
        var value: Float32 = 0
        var size = UInt32(MemoryLayout<Float32>.size)
        guard AudioObjectGetPropertyData(audioDeviceID, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }

    @discardableResult
    private func writeFloat(_ selector: AudioObjectPropertySelector, _ value: Float, element: UInt32) -> Bool {
        var address = Self.address(selector, element: element)
        var settable = DarwinBoolean(false)
        guard AudioObjectHasProperty(audioDeviceID, &address),
              AudioObjectIsPropertySettable(audioDeviceID, &address, &settable) == noErr,
              settable.boolValue else { return false }
        var value = Float32(value)
        return AudioObjectSetPropertyData(audioDeviceID, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &value) == noErr
    }

    private static func inputChannelCount(of deviceID: AudioDeviceID) -> Int {
        var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreamConfiguration,
                                                 mScope: kAudioObjectPropertyScopeInput,
                                                 mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &size) == noErr, size > 0 else { return 0 }
        let bufferList = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { bufferList.deallocate() }
        guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, bufferList) == noErr else { return 0 }
        let list = UnsafeMutableAudioBufferListPointer(bufferList.assumingMemoryBound(to: AudioBufferList.self))
        return list.reduce(0) { $0 + Int($1.mNumberChannels) }
    }

    private static func stringProperty(_ deviceID: AudioDeviceID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = AudioObjectPropertyAddress(mSelector: selector,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }
}

/// Enumerates input devices and forwards CoreAudio notifications.
final class CoreAudioDeviceProvider: InputDeviceProviding {
    private(set) var devices: [InputDevice] = []
    var onDevicesChanged: (() -> Void)?
    var onExternalChange: (() -> Void)?
    private var listenedDeviceIDs: [AudioDeviceID] = []
    private let queue = DispatchQueue.main

    init() {
        refreshDevices()
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &address, queue) { [weak self] _, _ in
            self?.refreshDevices()
            self?.onDevicesChanged?()
        }
    }

    private func refreshDevices() {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size) == noErr
        else { return }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &ids) == noErr
        else { return }

        devices = ids.compactMap(CoreAudioInputDevice.init(audioDeviceID:))
        subscribeToDeviceChanges(ids: devices.compactMap { ($0 as? CoreAudioInputDevice)?.audioDeviceID })
    }

    /// Mute guard input: listen for mute and volume changes on every input device.
    private func subscribeToDeviceChanges(ids: [AudioDeviceID]) {
        for deviceID in ids where !listenedDeviceIDs.contains(deviceID) {
            listenedDeviceIDs.append(deviceID)
            // Volume listeners cover main and per-channel elements, mirroring
            // the volume accessor fallback, so channel-only devices still
            // trip the guard.
            var addresses = [CoreAudioInputDevice.address(kAudioDevicePropertyMute)]
            for element in [kAudioObjectPropertyElementMain, 1, 2] {
                addresses.append(CoreAudioInputDevice.address(kAudioDevicePropertyVolumeScalar, element: element))
            }
            for var address in addresses {
                AudioObjectAddPropertyListenerBlock(deviceID, &address, queue) { [weak self] _, _ in
                    self?.onExternalChange?()
                }
            }
        }
    }
}
