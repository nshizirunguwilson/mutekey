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
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no dock icon
app.run()
