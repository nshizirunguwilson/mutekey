import Foundation

/// Translates hotkey presses and mode switches into engine calls.
/// Spec: toggle flips on key-down; push-to-talk is muted at rest,
/// open while the key is held.
public final class ModeController {
    private let engine: MuteEngine
    public private(set) var mode: MicMode

    public init(engine: MuteEngine, mode: MicMode) {
        self.engine = engine
        self.mode = mode
    }

    public func hotkeyDown() {
        switch mode {
        case .toggle: engine.toggle()
        case .pushToTalk: engine.setMuted(false)
        }
    }

    public func hotkeyUp() {
        if mode == .pushToTalk { engine.setMuted(true) }
    }

    public func setMode(_ newMode: MicMode) {
        guard newMode != mode else { return }
        mode = newMode
        applyBaseline()
    }

    /// Toggle mode baseline is unmuted; push-to-talk baseline is muted.
    /// Called on launch and on every mode switch.
    public func applyBaseline() {
        engine.setMuted(mode == .pushToTalk)
    }
}
