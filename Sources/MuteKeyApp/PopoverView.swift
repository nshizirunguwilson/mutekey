import MuteKeyCore
import SwiftUI

struct PopoverView: View {
    @ObservedObject var state: AppState
    var onCircleTap: () -> Void
    var onModeChange: (MicMode) -> Void
    var onLoginToggle: (Bool) -> Void

    private var ringColor: Color {
        state.isMuted
            ? Color(red: 0.659, green: 0.388, blue: 0.365) // #a8635d
            : Color(red: 0.373, green: 0.620, blue: 0.455) // #5f9e74
    }

    var body: some View {
        VStack(spacing: 0) {
            micCircle
                .padding(.top, 18)
            Text(state.isMuted ? "Microphone Muted" : "Microphone Live")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(state.isMuted ? .secondary : .primary)
                .padding(.top, 12)
            hintLine
                .padding(.top, 3)
                .padding(.bottom, 14)
            Divider()
            settingsRows
            Divider()
            footer
        }
        .frame(width: 280)
    }

    private var micCircle: some View {
        // Deliberate deviation from the mockup's fixed #3a3a3e: an adaptive
        // primary-tinted fill so the popover also works in light mode.
        // Glyph at 40pt reads as the mockup's ~44px optical size.
        ZStack {
            Circle()
                .fill(Color.primary.opacity(0.12))
            Circle()
                .strokeBorder(ringColor, lineWidth: 2.5)
            Image(systemName: state.isMuted ? "mic.slash.fill" : "mic.fill")
                .font(.system(size: 40, weight: .medium))
                .foregroundStyle(.primary)
        }
        .frame(width: 100, height: 100)
        .contentShape(Circle())
        .onTapGesture {
            // Display-only in push-to-talk (spec: a persistent toggle
            // contradicts the muted baseline).
            if state.mode == .toggle { onCircleTap() }
        }
        .accessibilityLabel(state.isMuted ? "Unmute microphone" : "Mute microphone")
    }

    @ViewBuilder
    private var hintLine: some View {
        if !state.hotkeyAvailable {
            Text("shortcut unavailable")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        } else {
            HStack(spacing: 4) {
                Text(hintPrefix)
                Text("⌃⌥M")
                    .font(.system(size: 10, weight: .medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.08)))
                    .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.primary.opacity(0.15)))
                Text(hintSuffix)
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
        }
    }

    private var hintPrefix: String { state.mode == .pushToTalk ? "Hold" : "Press" }
    private var hintSuffix: String {
        switch state.mode {
        case .pushToTalk: return "to talk"
        case .toggle: return state.isMuted ? "to unmute" : "to mute"
        }
    }

    private var settingsRows: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Mode")
                Spacer()
                Picker("", selection: Binding(get: { state.mode }, set: onModeChange)) {
                    Text("Toggle").tag(MicMode.toggle)
                    Text("Push to talk").tag(MicMode.pushToTalk)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 160)
            }
            HStack {
                Text("Launch at login")
                Spacer()
                Toggle("", isOn: Binding(get: { state.launchAtLogin }, set: onLoginToggle))
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
        }
        .font(.system(size: 13))
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var footer: some View {
        HStack {
            Text("MuteKey 1.0")
            Spacer()
            Button("Quit ⌘Q") { NSApp.terminate(nil) }
                .buttonStyle(.plain)
                .keyboardShortcut("q", modifiers: .command)
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}
