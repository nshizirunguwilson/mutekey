# MuteKey — Brainstorm and Design

Everything agreed during the brainstorming session on 2026-07-03. This is the source of truth for what v1 is and is not.

## What MuteKey is

A tiny native macOS menu bar utility for Apple Silicon Macs that mutes and unmutes the microphone system-wide with a global keyboard shortcut (Control+Alt+M). No dock icon, no main window: just a menu bar icon, a small popover, and an on-screen HUD confirmation.

## Decisions

### Audience and distribution
- Personal tool first (Wilson's M1 Pro MacBook), but built clean enough to share later as a signed DMG or GitHub release.
- Not App Store. Signing and notarization deferred until sharing actually happens.
- Repo is public-ready from day one: README, MIT license, proper .gitignore.

### Mute behavior
- **Scope: all input devices, plus a guard.** The hotkey mutes every input device present (built-in mic, AirPods, USB interfaces), not just the default one.
- **Mute guard:** CoreAudio property listeners watch every input device. If any app (Zoom, browsers) unmutes a device while MuteKey says muted, it is re-muted instantly. Devices plugged in while muted get muted on arrival.
- **Mute strategy per device:** hardware mute property where the device supports it; otherwise input volume set to 0 with the previous volume saved per device and restored on unmute.
- **Safety rule:** quitting MuteKey while muted unmutes first. On every launch the app first un-asserts any mute state left over from a previous run (hardware mute and saved volumes alike), then applies the current mode's baseline: Toggle starts unmuted, Push-to-talk starts muted. Never leave the user with a silently dead mic.
- **Volume restore floor:** if a device's saved pre-mute volume was 0 (or missing), unmute restores it to 50% instead, so "Live" always means actually audible.
- Muting hardware devices does not require microphone recording permission, so there is no TCC privacy prompt at first launch.

### Hotkey
- Fixed **Control+Alt+M** for v1. No custom hotkey recorder (explicitly cut from v1).
- Registered with the Carbon hotkey API: delivers both key-down and key-up, needed for push-to-talk, and requires no Accessibility permission.
- If registration fails (shortcut taken by another app), the app still runs; the popover shows a small "shortcut unavailable" note instead of the hotkey hint.

### Modes
- **Toggle** (default): Control+Alt+M flips mute; clicking the big circle in the popover does the same.
- **Push-to-talk:** baseline state is muted; holding Control+Alt+M opens the mic, releasing re-mutes. Entering the mode immediately mutes (including at launch if it is the saved mode); switching back to Toggle leaves the mic unmuted.
- In Push-to-talk mode the popover's hero circle is display-only (clicking is disabled) since a persistent toggle contradicts the mode's muted baseline; the hint line reads "Hold ⌃⌥M to talk".

### Feedback on toggle
- **Menu bar icon** always reflects state (see icon design below).
- **HUD** appears on every hotkey press, in both directions, fullscreen or not:
  - Style: classic macOS volume-HUD rounded square, roughly 132px, centered horizontally in the lower third of the main display.
  - Content: large mic glyph (slashed when muted) with the label "Muted" or "Live" underneath.
  - Fades out after about one second. Never takes focus, not clickable, never interrupts the foreground app.
  - Not shown for clicks inside the popover (the popover is already visible feedback).
- No sound cues in v1 (explicitly cut).

### V1 features
- Global hotkey toggle (Control+Alt+M)
- Toggle and Push-to-talk modes (segmented control in popover)
- Launch at login (switch in popover, via SMAppService)
- At-a-glance muted state in the menu bar
- Quit from the popover footer (⌘Q hint)

### Cut from v1 (YAGNI)
- Custom hotkey recorder
- Sound cues
- Per-device selection (we always mute everything)
- Settings window separate from the popover

## UI design (validated via mockups)

Mockup files live in `.superpowers/brainstorm/` (not committed). Final iteration: `option-a-ring-v7.html`, `menubar-icon.html` (option A), `hud-size-v2.html` (option B).

### Popover (~280px wide, native NSPopover with arrow)
Chosen direction: "Refined classic" — the reference app's skeleton, cleaner execution. Fully monochrome with one accent: a state ring.

- **Hero:** 100px circular button, flat neutral gray fill (#3a3a3e in dark mode), white mic glyph (~44px, SF Symbols `mic.fill` / `mic.slash.fill`). Clicking it toggles mute.
- **State ring:** thin border (~2.5px) around the circle. Desaturated green (#5f9e74) when live, desaturated red (#a8635d) when muted. No glow, no gradients, no animation-heavy effects (explicitly rejected).
- **Slash:** same white as the mic glyph, with the small gap SF Symbols draws natively. Not colored.
- **Status line:** "Microphone Live" (primary text color) or "Microphone Muted" (dimmed gray). Below it a small hint: "Press ⌃⌥M to mute/unmute" with the shortcut in a keycap chip.
- **Settings rows** (inline, no collapsible section): Mode segmented control (Toggle | Push to talk), Launch at login switch.
- **Footer:** "MuteKey 1.0" left, "Quit ⌘Q" right.
- System font (SF Pro) throughout: flagged against the approved-fonts preference and accepted, since a native menu bar app must use the system font to look native.
- No emojis anywhere. Vector glyphs (SF Symbols) only.

### Menu bar icon
- **Template images** so the system paints the icon black/white to match any menu bar background: this was the answer to the icon-blending-into-background concern.
- Live: plain mic. Muted: slashed mic, no color, no dot (option A, chosen after template-image discussion).

## Architecture

Single Swift app, SwiftUI UI layer, thin AppKit/CoreAudio integration layer. Target macOS 13+, universal binary, Apple Silicon first. `LSUIElement` (no dock icon). NSStatusItem + NSPopover hosting the SwiftUI popover view.

### Components (one job each)
1. **AudioController** — CoreAudio: enumerate input devices, get/set mute per device (hardware mute or volume-zero fallback), publish a single `isMuted`.
2. **MuteGuard** (lives inside AudioController) — property listeners for external unmutes and device arrivals; re-asserts state.
3. **HotkeyManager** — Carbon RegisterEventHotKey for ⌃⌥M, key-down and key-up events, drives toggle or push-to-talk.
4. **StatusItemController** — swaps template mic / slashed-mic icons on state change.
5. **HUDController** — borderless, non-activating floating NSPanel; shows the state square, fades after ~1s.
6. **SettingsStore** — UserDefaults for mode and saved device volumes; SMAppService for launch at login.

### Data flow
One source of truth: `AppState` (ObservableObject) holding `isMuted`, `mode`, `launchAtLogin`. AudioController owns the hardware truth and is the only writer of `isMuted` in AppState; hotkey and popover both call `AudioController.setMuted(_:)`, CoreAudio confirms, AudioController updates AppState, and icon, popover, and HUD all react to the same published value. No other component keeps its own copy of state.

### Error handling
- Devices rejecting the hardware mute property get the volume-zero fallback transparently.
- Device appearance/disappearance mid-session never throws; the guard reapplies state to whatever is present.
- Hotkey registration failure degrades gracefully (see Hotkey section).

### Testing
- AudioController decision logic (strategy per device, guard reactions, volume restore) behind a protocol; unit tests run against a fake device layer.
- Manual test checklist for real hardware: built-in mic, AirPods, USB interface, mute guard vs Zoom, push-to-talk hold, HUD over fullscreen.

## Working agreements
- Git from the start; commits are small, frequent, human, and meaningful (no generic messages, no Co-Authored-By lines, no em dashes anywhere).
- `me.txt` and `skills.zip` stay out of git (personal context and tooling, not project code).
