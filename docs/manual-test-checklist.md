# MuteKey manual test checklist

Run against a release bundle (./scripts/make-app.sh) on real hardware.

- [ ] Built-in mic mutes and unmutes via hotkey
- [ ] AirPods mute and unmute; connecting them while muted mutes them on arrival
- [ ] USB interface (if available) mutes; devices without hardware mute recover their exact volume
- [ ] Mute guard: while muted, raise input volume in System Settings and start a Zoom call; MuteKey re-mutes within a moment
- [ ] Push to talk: hold ctrl+alt+m to talk in a real call, release re-mutes
- [ ] HUD visible over a fullscreen app, both directions, fades on its own
- [ ] Popover matches design in light and dark menu bar appearances
- [ ] Quit while muted leaves the mic live
- [ ] Force-quit while muted, relaunch: mic restored to live on launch
- [ ] Launch at login works from the .app bundle
- [ ] Hotkey conflict: register ctrl+alt+m in another app first; MuteKey shows "shortcut unavailable" and still runs
