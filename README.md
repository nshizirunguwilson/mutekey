# MuteKey

A tiny native macOS menu bar app that mutes and unmutes your microphone system-wide with one shortcut: **Control + Alt + M**.

MuteKey mutes every input device at once (built-in mic, AirPods, USB interfaces), watches for apps like Zoom or your browser quietly turning the mic back on and re-mutes them instantly, and shows a volume-style HUD on every toggle so you always know the state, even in fullscreen.

<p align="center">
  <img src="docs/screenshot-live.png" width="330" alt="MuteKey popover, microphone live">
  <img src="docs/screenshot-muted.png" width="330" alt="MuteKey popover, microphone muted">
</p>

## Install

1. Download `MuteKey-1.0.dmg` from the [latest release](../../releases/latest).
2. Open it and drag **MuteKey** into **Applications**.
3. First launch only: right-click MuteKey in Applications and choose **Open**, then confirm. macOS shows this warning because the app is not notarized by Apple; the source is right here if you want to audit or build it yourself.

The mic icon appears in your menu bar. That is the whole app.

## Use

| Action | How |
|---|---|
| Mute / unmute | Press Control + Alt + M anywhere |
| Same, with the mouse | Click the menu bar icon, then click the big circle |
| Push to talk | Switch Mode to "Push to talk": the mic stays muted and is live only while you hold Control + Alt + M |
| Start with your Mac | Flip "Launch at login" in the popover |
| Quit | Open the popover and press Cmd + Q |

A small HUD square confirms every hotkey press ("Muted" or "Live") and fades after a second. It works over fullscreen apps.

## Good to know

- **No privacy prompts.** MuteKey never records audio; it only flips CoreAudio device controls, so macOS never asks for microphone or accessibility permission.
- **Muted means muted.** If an app un-mutes a device behind your back, MuteKey re-mutes it within a moment. Devices you plug in while muted get muted on arrival.
- **Never a dead mic.** Quitting while muted unmutes first, and after a crash the next launch restores your input volumes.
- Devices that expose neither a mute control nor an input volume to macOS (some virtual or driver-less devices) cannot be muted by anyone, including MuteKey.

## Build from source

Requires macOS 13+ and Xcode command line tools.

```bash
git clone https://github.com/nshizirunguwilson/mutekey.git
cd mutekey
swift test              # unit tests
swift run MuteKeyApp    # run from source (launch at login needs the bundle)
./scripts/make-app.sh   # build/MuteKey.app, universal binary
./scripts/make-dmg.sh   # build/MuteKey-1.0.dmg
```

Design decisions live in [brainstorm.md](brainstorm.md), the implementation plan in [docs/superpowers/plans/](docs/superpowers/plans/), and the hardware test checklist in [docs/manual-test-checklist.md](docs/manual-test-checklist.md).

## License

MIT, see [LICENSE](LICENSE).
