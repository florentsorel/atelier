import AppKit
import SwiftUI

/// A stand-in for the attention queue: a floating panel on every Space that does not take
/// focus from the app the user is in.
final class LabAttentionPanelController: NSWindowController, NSWindowDelegate {
    private weak var lab: SpacesLab?

    init(lab: SpacesLab) {
        self.lab = lab
        let panel = NSPanel(
            contentRect: CGRect(x: 0, y: 0, width: 300, height: 260),
            styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.title = String(localized: "Attention", comment: "Title of the floating attention queue panel.")
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.isReleasedWhenClosed = false
        // `.fullScreenNone` and the absence of `.canJoinAllApplications` do not keep the panel out of
        // other apps' full-screen Spaces on macOS 27: it shows there anyway. `SpacesLab` hides it.
        panel.collectionBehavior = [.canJoinAllSpaces, .ignoresCycle, .fullScreenNone]
        panel.contentMinSize = CGSize(width: 240, height: 160)
        let content = NSHostingController(rootView: LabAttentionPanelView(lab: lab))
        content.sizingOptions = []
        panel.contentViewController = content
        if panel.setFrameUsingName("AttentionPanel") == false {
            panel.setContentSize(CGSize(width: 300, height: 260))
            panel.center()
        }
        panel.setFrameAutosaveName("AttentionPanel")
        super.init(window: panel)
        panel.delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func windowWillClose(_ notification: Notification) {
        lab?.attentionPanelDidClose()
    }
}
