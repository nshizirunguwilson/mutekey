import Foundation

/// One microphone input device. Implementations: CoreAudio (app), FakeInputDevice (tests).
public protocol InputDevice: AnyObject {
    /// Stable identifier (CoreAudio device UID).
    var id: String { get }
    var name: String { get }
    /// Whether the hardware exposes a settable mute control.
    var supportsHardwareMute: Bool { get }
    /// Hardware mute state. Only meaningful when supportsHardwareMute.
    var isHardwareMuted: Bool { get set }
    /// Input volume in 0...1.
    var volume: Float { get set }
}

/// Supplies the current set of input devices and change notifications.
/// MuteEngine owns both callbacks; do not attach a second listener.
public protocol InputDeviceProviding: AnyObject {
    var devices: [InputDevice] { get }
    /// Fired when devices appear or disappear.
    var onDevicesChanged: (() -> Void)? { get set }
    /// Fired when some other process changes a device's mute or volume.
    var onExternalChange: (() -> Void)? { get set }
}

/// Persists pre-mute volumes per device so unmute can restore them.
public protocol VolumeMemory: AnyObject {
    func savedVolume(for deviceID: String) -> Float?
    func setSavedVolume(_ volume: Float?, for deviceID: String)
}
