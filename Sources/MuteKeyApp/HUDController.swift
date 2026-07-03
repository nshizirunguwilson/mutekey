import AppKit
import SwiftUI

/// Volume-HUD style confirmation. Shows on every hotkey press (both
/// directions), never for popover clicks. Non-activating, click-through,
/// bottom third of the main display, fades after about a second.
///
/// One persistent panel, reused across shows. Creating a fresh panel per
/// press let an in-flight fade animation orphan a fully opaque panel on
/// rapid re-shows (e.g. push-to-talk down then up).
final class HUDController {
    private let size = NSSize(width: 132, height: 132)
    private var fadeWorkItem: DispatchWorkItem?

    private lazy var hosting = NSHostingView(rootView: HUDView(muted: false))

    private lazy var panel: NSPanel = {
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered,
                            defer: false)
        panel.contentView = hosting
        // NSPanel defaults isReleasedWhenClosed to true; with ARC still
        // holding the panel, closing would over-release and crash.
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.level = .statusBar
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.hidesOnDeactivate = false
        return panel
    }()

    /// Visible for the --hud-test debug flag.
    var isVisible: Bool { panel.isVisible && panel.alphaValue > 0 }

    func show(muted: Bool) {
        fadeWorkItem?.cancel()
        hosting.rootView = HUDView(muted: muted)

        if let screen = NSScreen.main {
            let x = screen.frame.midX - size.width / 2
            let y = screen.frame.minY + screen.frame.height * 0.18
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }
        // Zero-duration animator write replaces any in-flight fade animation
        // instead of fighting it.
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0
            panel.animator().alphaValue = 1
        }
        panel.orderFrontRegardless()

        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.35
                self.panel.animator().alphaValue = 0
            }, completionHandler: { [weak self] in
                guard let self else { return }
                // A newer show() may have reset alpha mid-fade; only hide
                // when the fade actually finished.
                if self.panel.alphaValue == 0 { self.panel.orderOut(nil) }
            })
        }
        fadeWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
    }
}
