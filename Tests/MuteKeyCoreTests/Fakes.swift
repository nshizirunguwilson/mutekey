import Foundation
@testable import MuteKeyCore

final class FakeInputDevice: InputDevice {
    let id: String
    let name: String
    let supportsHardwareMute: Bool
    var isHardwareMuted = false
    var volume: Float

    init(id: String, name: String = "Fake Mic", supportsHardwareMute: Bool, volume: Float = 0.8) {
        self.id = id
        self.name = name
        self.supportsHardwareMute = supportsHardwareMute
        self.volume = volume
    }
}

final class FakeProvider: InputDeviceProviding {
    var devices: [InputDevice] = []
    var onDevicesChanged: (() -> Void)?
    var onExternalChange: (() -> Void)?

    func add(_ device: FakeInputDevice) {
        devices.append(device)
        onDevicesChanged?()
    }
}

final class InMemoryVolumeMemory: VolumeMemory {
    var storage: [String: Float] = [:]
    func savedVolume(for deviceID: String) -> Float? { storage[deviceID] }
    func setSavedVolume(_ volume: Float?, for deviceID: String) { storage[deviceID] = volume }
}
