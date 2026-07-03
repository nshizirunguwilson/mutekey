import Foundation

public enum MicMode: String, CaseIterable {
    case toggle
    case pushToTalk
}

/// UserDefaults-backed settings. Also serves as the app's VolumeMemory
/// so saved pre-mute volumes survive crashes.
public final class SettingsStore: VolumeMemory {
    private enum Keys {
        static let mode = "mode"
        static let savedVolumes = "savedVolumes"
    }
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public var mode: MicMode {
        get { MicMode(rawValue: defaults.string(forKey: Keys.mode) ?? "") ?? .toggle }
        set { defaults.set(newValue.rawValue, forKey: Keys.mode) }
    }

    public func savedVolume(for deviceID: String) -> Float? {
        let dict = defaults.dictionary(forKey: Keys.savedVolumes) as? [String: Double]
        return dict?[deviceID].map(Float.init)
    }

    public func setSavedVolume(_ volume: Float?, for deviceID: String) {
        var dict = (defaults.dictionary(forKey: Keys.savedVolumes) as? [String: Double]) ?? [:]
        dict[deviceID] = volume.map(Double.init)
        defaults.set(dict, forKey: Keys.savedVolumes)
    }
}
