import AppKit
import SwiftUI

/// The floating panel of a push-to-talk attempt: on every Space, over full-screen apps, without
/// activating Atelier or taking focus from the app in front while the user speaks.
final class VoicePanelController: NSWindowController {
    init(lab: VoiceLab) {
        let panel = VoicePanel(
            contentRect: CGRect(x: 0, y: 0, width: VoicePanelView.width, height: 120),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = true
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient]
        panel.title = String(localized: "Voice Command", comment: "Accessibility title of the floating voice panel.")
        let content = NSHostingController(rootView: VoicePanelView(lab: lab))
        content.sizingOptions = .preferredContentSize
        panel.contentViewController = content
        super.init(window: panel)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    /// Shows the panel near the top of the screen the user works on. It takes key focus only when
    /// it waits for a decision, so that Return and Escape reach it.
    func show(takingKeyFocus: Bool) {
        guard let panel = window else { return }
        if panel.isVisible == false {
            let screen = NSScreen.main ?? NSScreen.screens.first
            if let frame = screen?.visibleFrame {
                let size = panel.frame.size
                panel.setFrameOrigin(CGPoint(x: frame.midX - size.width / 2, y: frame.maxY - size.height - frame.height * 0.18))
            }
        }
        if takingKeyFocus {
            panel.makeKeyAndOrderFront(nil)
        } else {
            panel.orderFrontRegardless()
        }
        panel.invalidateShadow()
    }

    func hide() {
        window?.orderOut(nil)
    }
}

/// A borderless panel cannot become key unless it says so. It grows and shrinks downward, so that
/// its top edge stays where the user looks.
private final class VoicePanel: NSPanel {
    override var canBecomeKey: Bool { true }

    override func setContentSize(_ size: NSSize) {
        let top = frame.maxY
        super.setContentSize(size)
        setFrameOrigin(CGPoint(x: frame.minX, y: top - frame.height))
    }
}
