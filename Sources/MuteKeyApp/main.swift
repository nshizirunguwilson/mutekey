import AppKit
import Foundation
import MuteKeyCore

// Debug entry points so the CoreAudio layer can be exercised before the UI exists.
// swift run MuteKeyApp --list-devices
// swift run MuteKeyApp --toggle-test
let arguments = CommandLine.arguments
if arguments.contains("--list-devices") {
    let provider = CoreAudioDeviceProvider()
    for device in provider.devices {
        print("\(device.name) [\(device.id)] hwMute=\(device.supportsHardwareMute) volume=\(device.volume)")
    }
    exit(0)
}
if arguments.contains("--toggle-test") {
    let provider = CoreAudioDeviceProvider()
    let engine = MuteEngine(provider: provider, volumeMemory: SettingsStore())
    print("Muting all inputs for 3 seconds...")
    engine.setMuted(true)
    Thread.sleep(forTimeInterval: 3)
    engine.setMuted(false)
    print("Unmuted. Check System Settings > Sound > Input recovered.")
    exit(0)
}
if arguments.contains("--hud-test") {
    // Exercises the HUD lifecycle without a keyboard: rapid re-shows like a
    // push-to-talk press, then asserts the panel actually went away.
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let hud = HUDController()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { hud.show(muted: false) }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { hud.show(muted: true) }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { hud.show(muted: false) }
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
        print(hud.isVisible ? "mid-check PASS: hud visible while fresh" : "mid-check FAIL: hud gone too early")
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
        print(hud.isVisible ? "HUD-TEST FAIL: panel still visible" : "HUD-TEST PASS: panel gone")
        exit(hud.isVisible ? 1 : 0)
    }
    app.run()
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no dock icon
app.run()
