import AppKit
import SwiftUI

/// Volume-HUD style confirmation. Shows on every hotkey press (both
/// directions), never for popover clicks. Non-activating, click-through,
/// bottom third of the main display, fades after about a second.
final class HUDController {
    private var panel: NSPanel?
    private var fadeWorkItem: DispatchWorkItem?

    func show(muted: Bool) {
        fadeWorkItem?.cancel()
        panel?.close()

        let hosting = NSHostingView(rootView: HUDView(muted: muted))
        let size = NSSize(width: 132, height: 132)
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered,
                            defer: false)
        panel.contentView = hosting
        // NSPanel defaults isReleasedWhenClosed to true; with ARC still
        // holding self.panel, close() would over-release and crash on the
        // second rapid hotkey press.
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .statusBar
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.hidesOnDeactivate = false

        if let screen = NSScreen.main {
            let x = screen.frame.midX - size.width / 2
            let y = screen.frame.minY + screen.frame.height * 0.18
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
        panel.alphaValue = 1
        panel.orderFrontRegardless()
        self.panel = panel

        let work = DispatchWorkItem { [weak self] in
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.35
                panel.animator().alphaValue = 0
            }, completionHandler: {
                panel.close()
                if self?.panel === panel { self?.panel = nil }
            })
        }
        fadeWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
    }
}
