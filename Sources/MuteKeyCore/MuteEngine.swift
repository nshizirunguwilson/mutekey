import Foundation

/// The only writer of mute state. Applies the right strategy per device,
/// remembers pre-mute volumes, and publishes state changes.
public final class MuteEngine {
    private let provider: InputDeviceProviding
    private let volumeMemory: VolumeMemory
    /// Volume restored when the saved pre-mute volume was 0 or unknown,
    /// so "Live" always means audible (spec: volume restore floor).
    public static let restoreFloor: Float = 0.5

    public private(set) var isMuted = false
    public var onStateChange: ((Bool) -> Void)?

    public init(provider: InputDeviceProviding, volumeMemory: VolumeMemory) {
        self.provider = provider
        self.volumeMemory = volumeMemory
        provider.onExternalChange = { [weak self] in
            guard let self, self.isMuted else { return }
            for device in self.provider.devices { self.apply(muted: true, to: device) }
        }
        provider.onDevicesChanged = { [weak self] in
            guard let self, self.isMuted else { return }
            for device in self.provider.devices { self.apply(muted: true, to: device) }
        }
    }

    public func setMuted(_ muted: Bool) {
        for device in provider.devices {
            apply(muted: muted, to: device)
        }
        if isMuted != muted {
            isMuted = muted
            onStateChange?(muted)
        }
    }

    public func toggle() { setMuted(!isMuted) }

    /// Launch and quit safety: force everything audible and forget saved volumes.
    public func resetToUnmuted() {
        for device in provider.devices {
            if device.supportsHardwareMute {
                device.isHardwareMuted = false
            }
            if let saved = volumeMemory.savedVolume(for: device.id) {
                device.volume = saved > 0 ? saved : Self.restoreFloor
            }
            volumeMemory.setSavedVolume(nil, for: device.id)
        }
        if isMuted {
            isMuted = false
            onStateChange?(false)
        }
    }

    private func apply(muted: Bool, to device: InputDevice) {
        // Write only on change: same-value writes can re-fire CoreAudio
        // listeners and send the guard chasing its own tail.
        if device.supportsHardwareMute {
            if device.isHardwareMuted != muted { device.isHardwareMuted = muted }
            return
        }
        if muted {
            if volumeMemory.savedVolume(for: device.id) == nil {
                volumeMemory.setSavedVolume(device.volume, for: device.id)
            }
            if device.volume != 0 { device.volume = 0 }
        } else {
            if let saved = volumeMemory.savedVolume(for: device.id) {
                device.volume = saved > 0 ? saved : Self.restoreFloor
                volumeMemory.setSavedVolume(nil, for: device.id)
            } else if device.volume == 0 {
                // Never muted by us but silent anyway: lift to the floor.
                // A device already live keeps its volume untouched.
                device.volume = Self.restoreFloor
            }
        }
    }
}
