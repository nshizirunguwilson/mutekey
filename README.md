# MuteKey

A tiny native macOS menu bar utility that mutes and unmutes every microphone input device system-wide with one global shortcut: **Control+Alt+M**. It watches for apps that quietly turn your mic back on and re-mutes them instantly, shows a volume-style HUD so you always know the state (even in fullscreen), and supports a push-to-talk mode where the mic is only open while you hold the shortcut.

![MuteKey popover](docs/screenshot.png)

## Features

- Global hotkey toggle (Control+Alt+M), no Accessibility permission needed
- Mutes all input devices: built-in mic, AirPods, USB interfaces
- Mute guard: re-mutes anything an app unmutes behind your back
- Toggle and Push-to-talk modes
- HUD confirmation on every hotkey press
- Launch at login
- No dock icon, no audio recording, no privacy prompts

## Requirements

macOS 13+, Apple Silicon or Intel.

## Build

```bash
swift test              # run the unit tests
swift run MuteKeyApp    # run from source
./scripts/make-app.sh   # build build/MuteKey.app (universal, ad-hoc signed)
```

Design decisions and the full product spec live in [brainstorm.md](brainstorm.md). Manual hardware verification steps are in [docs/manual-test-checklist.md](docs/manual-test-checklist.md).

## License

MIT, see [LICENSE](LICENSE).
