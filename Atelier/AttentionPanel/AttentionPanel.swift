import AppKit
import AtelierCore
import Observation
import SwiftUI

/// The attention queue as a floating panel on every Space. It never takes focus from the app
/// the user is in, and steps aside while another app is in full screen.
@Observable
final class AttentionPanel: NSObject, NSWindowDelegate {
    /// What the user asked for. The panel can still be out of view over a full-screen app.
    private(set) var isShown: Bool

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let makeContent: () -> AnyView
    @ObservationIgnored private var panel: NSPanel?
    @ObservationIgnored private var spaceChanges: Task<Void, Never>?
    @ObservationIgnored private var isTerminating = false

    private static let isShownKey = "AttentionPanel.isShown"
    private static let frameName = "AttentionQueuePanel"
    private static let defaultSize = CGSize(width: 340, height: 420)

    init(defaults: UserDefaults = .standard, content: @escaping () -> some View) {
        self.defaults = defaults
        makeContent = { AnyView(content()) }
        isShown = defaults.object(forKey: Self.isShownKey) as? Bool ?? true
        super.init()
    }

    /// Shows the panel at launch if the user left it shown.
    func restore() {
        if isShown {
            show()
        }
        spaceChanges = Task { [weak self] in
            for await _ in NSWorkspace.shared.notificationCenter.notifications(named: NSWorkspace.activeSpaceDidChangeNotification) {
                await self?.followActiveSpace()
            }
        }
    }

    func show() {
        let panel = panel ?? makePanel()
        self.panel = panel
        setShown(true)
        if isOverFullScreenApp(panel) == false {
            panel.orderFrontRegardless()
        }
        Task { await followActiveSpace() }
    }

    func hide() {
        panel?.orderOut(nil)
        setShown(false)
    }

    func toggle() {
        isShown ? hide() : show()
    }

    /// AppKit closes every window when the app quits. That close keeps the panel shown, so
    /// that it comes back at the next launch.
    func appWillTerminate() {
        isTerminating = true
    }

    func windowWillClose(_ notification: Notification) {
        guard isTerminating == false else { return }
        setShown(false)
    }

    private func setShown(_ isShown: Bool) {
        self.isShown = isShown
        defaults.set(isShown, forKey: Self.isShownKey)
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(
            contentRect: CGRect(origin: .zero, size: Self.defaultSize),
            styleMask: [.titled, .closable, .resizable, .utilityWindow, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.title = String(localized: "Attention Queue", comment: "Title of the floating panel that lists the tasks waiting for the user.")
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.isReleasedWhenClosed = false
        // `.fullScreenNone` and the absence of `.canJoinAllApplications` do not keep the panel out
        // of other apps' full-screen Spaces: it shows there anyway (docs/phase-0/spaces.md).
        // `followActiveSpace()` hides it there.
        panel.collectionBehavior = [.canJoinAllSpaces, .ignoresCycle, .fullScreenNone]
        panel.contentMinSize = CGSize(width: 280, height: 200)
        let content = NSHostingController(rootView: makeContent())
        content.sizingOptions = []
        panel.contentViewController = content
        if panel.setFrameUsingName(Self.frameName) == false || Self.isOnAScreen(panel.frame) == false {
            panel.setContentSize(Self.defaultSize)
            if let screen = NSScreen.main?.visibleFrame {
                let margin = 16.0
                panel.setFrameTopLeftPoint(CGPoint(x: screen.maxX - panel.frame.width - margin, y: screen.maxY - margin))
            } else {
                panel.center()
            }
        }
        panel.setFrameAutosaveName(Self.frameName)
        panel.delegate = self
        return panel
    }

    /// A frame saved on a display that is no longer connected would keep the panel out of view.
    private static func isOnAScreen(_ frame: CGRect) -> Bool {
        NSScreen.screens.contains { $0.visibleFrame.intersects(frame) }
    }

    /// Hides the panel while another app is in full screen and shows it again elsewhere.
    /// No API says whether a Space is full screen, so this uses the heuristic of spike 2.
    private func followActiveSpace() async {
        guard isShown, let panel else { return }
        // Workaround: the window list can lag behind the Space change notification by a moment,
        // so the check runs once at once and once a little later.
        for attempt in 0..<2 {
            if attempt > 0 {
                try? await Task.sleep(for: .milliseconds(300))
            }
            guard isShown else { return }
            let isFullScreen = isOverFullScreenApp(panel)
            if isFullScreen, panel.isVisible {
                panel.orderOut(nil)
            } else if isFullScreen == false, panel.isVisible == false {
                panel.orderFrontRegardless()
            }
        }
    }

    /// Each display has its own active Space: another app in full screen on one display leaves
    /// the panel in view on the others. Only the display the panel is on counts.
    private func isOverFullScreenApp(_ panel: NSPanel) -> Bool {
        let displays = OnScreenWindow.displayBounds()
        guard let primaryHeight = NSScreen.screens.first?.frame.height else { return false }
        let frame = DisplayGeometry.windowServerRect(fromAppKit: panel.frame, primaryDisplayHeight: primaryHeight)
        let display = DisplayGeometry.display(containing: frame, among: displays)
        return FullScreenSpaceDetector.isFullScreenSpace(
            windows: OnScreenWindow.activeSpace(),
            displays: display.map { [$0] } ?? displays,
            excludingProcessID: ProcessInfo.processInfo.processIdentifier
        )
    }
}
