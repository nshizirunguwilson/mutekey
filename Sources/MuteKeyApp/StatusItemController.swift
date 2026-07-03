import AppKit
import Combine
import SwiftUI

/// Owns the menu bar item and the popover. Template images keep the icon
/// legible on any menu bar background (spec decision).
final class StatusItemController {
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private var cancellable: AnyCancellable?

    init(state: AppState, popoverView: some View) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        popover = NSPopover()
        popover.behavior = .transient
        let hosting = NSHostingController(rootView: popoverView)
        // NSHostingController tracks preferredContentSize by default, and
        // NSPopover follows it, so tiny ideal-size differences between the
        // live and muted states moved the whole popover. Turn tracking off
        // entirely and pin the size measured once at creation.
        hosting.sizingOptions = []
        popover.contentViewController = hosting
        popover.contentSize = hosting.view.fittingSize

        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePopover)

        cancellable = state.$isMuted.sink { [weak self] muted in
            self?.updateIcon(muted: muted)
        }
        updateIcon(muted: state.isMuted)
    }

    private func updateIcon(muted: Bool) {
        let symbol = muted ? "mic.slash.fill" : "mic.fill"
        guard let base = NSImage(systemSymbolName: symbol, accessibilityDescription: muted ? "Microphone muted" : "Microphone live")?
            .withSymbolConfiguration(.init(pointSize: 15, weight: .regular))
        else { return }
        // The two symbols have different intrinsic sizes; swapping them
        // directly re-lays-out the status button, and the open popover
        // re-anchors 2pt lower. Draw both into one fixed-size canvas so the
        // button geometry never changes.
        let canvas = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { rect in
            let size = base.size
            base.draw(in: NSRect(x: (rect.width - size.width) / 2,
                                 y: (rect.height - size.height) / 2,
                                 width: size.width,
                                 height: size.height))
            return true
        }
        canvas.isTemplate = true
        statusItem.button?.image = canvas
    }

    // MARK: - Debug hooks for --popover-move-test

    func showPopoverForTesting() {
        guard let button = statusItem.button, !popover.isShown else { return }
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    var popoverWindowFrame: NSRect? {
        popover.contentViewController?.view.window?.frame
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
