import Combine
import Foundation
import MuteKeyCore

/// Single source of truth for the UI. MuteEngine is the only writer of isMuted.
final class AppState: ObservableObject {
    @Published fileprivate(set) var isMuted = false
    @Published var mode: MicMode = .toggle
    @Published var launchAtLogin = false
    @Published var hotkeyAvailable = true
}

extension AppState {
    /// Called from MuteEngine.onStateChange only.
    func engineDidChangeMute(_ muted: Bool) {
        isMuted = muted
    }
}
