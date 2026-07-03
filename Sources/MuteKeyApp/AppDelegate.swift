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
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Spec safety rule: never leave a silently dead mic behind.
        engine.resetToUnmuted()
    }
}
