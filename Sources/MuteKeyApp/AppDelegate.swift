import AppKit
import MuteKeyCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = SettingsStore()
    private let state = AppState()
    private var provider: CoreAudioDeviceProvider!
    private var engine: MuteEngine!
    private var modeController: ModeController!
    private let hotkey = HotkeyManager()
    private let hud = HUDController()
    private var statusItemController: StatusItemController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        provider = CoreAudioDeviceProvider()
        engine = MuteEngine(provider: provider, volumeMemory: settings)
        engine.onStateChange = { [weak self] muted in
            self?.state.engineDidChangeMute(muted)
        }

        // Spec safety rule: clear anything left over from a previous run,
        // then apply the saved mode's baseline.
        engine.resetToUnmuted()
        modeController = ModeController(engine: engine, mode: settings.mode)
        modeController.applyBaseline()
        state.mode = settings.mode
        state.launchAtLogin = LoginItem.isEnabled

        state.hotkeyAvailable = hotkey.register()
        hotkey.onKeyDown = { [weak self] in
            guard let self else { return }
            self.modeController.hotkeyDown()
            self.hud.show(muted: self.engine.isMuted)
        }
        hotkey.onKeyUp = { [weak self] in
            guard let self, self.modeController.mode == .pushToTalk else { return }
            self.modeController.hotkeyUp()
            self.hud.show(muted: self.engine.isMuted)
        }

        let popover = PopoverView(
            state: state,
            onCircleTap: { [weak self] in self?.engine.toggle() },
            onModeChange: { [weak self] mode in
                guard let self else { return }
                self.modeController.setMode(mode)
                self.settings.mode = mode
                self.state.mode = mode
            },
            onLoginToggle: { [weak self] enabled in
                if LoginItem.setEnabled(enabled) { self?.state.launchAtLogin = enabled }
            }
        )
        statusItemController = StatusItemController(state: state, popoverView: popover)

        if CommandLine.arguments.contains("--popover-move-test") {
            runPopoverMoveTest()
        }
    }

    /// Opens the popover, snapshots frame and pixels in the live state,
    /// toggles mute, snapshots again, prints both, exits. Ground truth for
    /// the popover-moves-when-muting bug.
    private func runPopoverMoveTest() {
        let outDir = ProcessInfo.processInfo.environment["MUTEKEY_TEST_DIR"] ?? NSTemporaryDirectory()
        func capture(_ frame: NSRect?, name: String) {
            guard let frame, let screen = NSScreen.main else { return }
            // screencapture wants top-left origin screen coordinates.
            let pad: CGFloat = 30
            let x = frame.origin.x - pad
            let y = screen.frame.height - (frame.origin.y + frame.height) - pad
            let w = frame.width + pad * 2
            let h = frame.height + pad * 2
            let path = (outDir as NSString).appendingPathComponent(name)
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            task.arguments = ["-x", "-R\(Int(x)),\(Int(y)),\(Int(w)),\(Int(h))", path]
            try? task.run()
            task.waitUntilExit()
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.statusItemController.showPopoverForTesting()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            print("live  frame: \(String(describing: self.statusItemController.popoverWindowFrame))")
            capture(self.statusItemController.popoverWindowFrame, name: "popover-live.png")
            self.engine.setMuted(true)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            print("muted frame: \(String(describing: self.statusItemController.popoverWindowFrame))")
            capture(self.statusItemController.popoverWindowFrame, name: "popover-muted.png")
            self.engine.setMuted(false)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { exit(0) }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Spec safety rule: never leave a silently dead mic behind.
        engine.resetToUnmuted()
    }
}
