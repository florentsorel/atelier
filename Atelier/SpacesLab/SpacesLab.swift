import AppKit
import AtelierCore
import Observation
import os

/// Runs the phase 0 check on macOS Spaces: detach placeholder widgets into windows, follow which
/// Space they are on, bring them back, and float an attention panel on every Space.
@Observable
final class SpacesLab {
    /// Shared because macOS restores widget windows through a class method, before any view exists.
    static let shared = SpacesLab()

    private(set) var board: WidgetBoard
    private(set) var presence: [WidgetKind: SpacePresence] = [:]
    private(set) var events: [SpacesLabEvent] = []
    private(set) var isAttentionPanelShown = false

    /// Hides the attention panel while another app is in full screen. The panel's collection
    /// behavior cannot do it: the panel shows in other apps' full-screen Spaces even without the
    /// behaviors meant for that.
    var hidesAttentionPanelOverFullScreen = false {
        didSet { Task { await updateAttentionPanelVisibility() } }
    }

    /// The app's own value for the system setting "Close windows when quitting an application".
    /// macOS restores windows, and their Spaces, only when windows are kept at quit.
    var keepsWindowsWhenQuitting: Bool {
        didSet {
            if keepsWindowsWhenQuitting {
                defaults.set(true, forKey: Self.keepWindowsKey)
            } else {
                defaults.removeObject(forKey: Self.keepWindowsKey)
            }
        }
    }

    @ObservationIgnored private var isTerminating = false
    @ObservationIgnored private var windows: [WidgetKind: WidgetWindowController] = [:]
    @ObservationIgnored private var attentionPanel: LabAttentionPanelController?
    @ObservationIgnored private var spaceChanges: Task<Void, Never>?
    @ObservationIgnored private let defaults: UserDefaults

    /// The id of the lab's SwiftUI scene, which SwiftUI also uses as its window's frame autosave name.
    static let labWindowID = "spaces-lab"
    private static let boardKey = "SpacesLab.board"
    private static let keepWindowsKey = "NSQuitAlwaysKeepsWindows"
    private static let maximumEvents = 200
    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "SpacesLab")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.data(forKey: Self.boardKey).flatMap { try? JSONDecoder().decode(WidgetBoard.self, from: $0) }
        board = saved ?? WidgetBoard(widgets: WidgetKind.allCases)
        keepsWindowsWhenQuitting = defaults.bool(forKey: Self.keepWindowsKey)
        spaceChanges = Task { [weak self] in
            for await _ in NSWorkspace.shared.notificationCenter.notifications(named: NSWorkspace.activeSpaceDidChangeNotification) {
                await self?.activeSpaceDidChange()
            }
        }
    }

    // MARK: Detach and attach

    func detach(_ kind: WidgetKind) {
        guard board.detach(kind) else { return }
        saveBoard()
        let anchor = (NSApp.windows.first { $0.frameAutosaveName == Self.labWindowID } ?? NSApp.keyWindow)?.frame
        let controller = makeWindow(for: kind)
        controller.placeWindow {
            let screens = NSScreen.screens.map(\.visibleFrame)
            let step = board.detachedWidgets.count
            guard let anchor else {
                return WindowFrameFitter.cascade(
                    size: WidgetWindowController.defaultSize,
                    from: NSScreen.main?.visibleFrame ?? .zero,
                    step: step,
                    in: screens
                )
            }
            return WindowFrameFitter.cascade(size: WidgetWindowController.defaultSize, from: anchor, step: step, in: screens)
        }
        controller.showWindow(nil)
        record(String(localized: "Detached \(kind.title) into its own window.", comment: "Spaces Lab journal line."))
        refreshPresence()
    }

    func attach(_ kind: WidgetKind) {
        guard board.attach(kind) else { return }
        saveBoard()
        windows.removeValue(forKey: kind)?.closeForAttach()
        record(String(localized: "Attached \(kind.title) to the lab window.", comment: "Spaces Lab journal line."))
        refreshPresence()
    }

    /// AppKit closes every window when the app quits. Those closes keep the widgets detached, so
    /// that they come back in their own windows at the next launch.
    func appWillTerminate() {
        isTerminating = true
    }

    func widgetWindowClosedByUser(_ kind: WidgetKind) {
        windows.removeValue(forKey: kind)
        guard isTerminating == false, board.windowClosed(kind) else { return }
        saveBoard()
        record(String(localized: "Closed the \(kind.title) window: the widget is docked again.", comment: "Spaces Lab journal line."))
        refreshPresence()
    }

    // MARK: Spaces

    /// Activates the widget's window. When the window is on another Space, macOS switches there.
    func show(_ kind: WidgetKind) {
        guard let controller = windows[kind], let window = controller.window else { return }
        let before = controller.presence
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        record(String(
            localized: "Activated \(kind.title), which was \(before.title.localizedLowercase).",
            comment: "Spaces Lab journal line. The second argument says where the window was."
        ))
    }

    /// Moves the widget's window to the Space the user is on. Public APIs can do this, but cannot
    /// send a window to any other Space.
    func bringToActiveSpace(_ kind: WidgetKind) async {
        guard let window = windows[kind]?.window else { return }
        // Workaround: a window that leaves "all Spaces" stays on the active one, but only once the
        // window server has applied "all Spaces", which takes a moment. Removing it at once leaves the
        // window where it was. `.moveToActiveSpace` does not help: macOS switches to the window's
        // Space when the app activates, before moving it. Remove this if macOS gets a public API to
        // move a window to a Space.
        window.collectionBehavior.insert(.canJoinAllSpaces)
        try? await Task.sleep(for: .milliseconds(250))
        window.collectionBehavior.remove(.canJoinAllSpaces)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        record(String(localized: "Brought \(kind.title) to this Space.", comment: "Spaces Lab journal line."))
        refreshPresence()
    }

    func isOnAllSpaces(_ kind: WidgetKind) -> Bool {
        presence[kind] == .allSpaces
    }

    func setOnAllSpaces(_ kind: WidgetKind, _ isOnAllSpaces: Bool) {
        guard let window = windows[kind]?.window else { return }
        if isOnAllSpaces {
            window.collectionBehavior.remove(.moveToActiveSpace)
            window.collectionBehavior.insert(.canJoinAllSpaces)
            record(String(localized: "Put \(kind.title) on all Spaces.", comment: "Spaces Lab journal line."))
        } else {
            window.collectionBehavior.remove(.canJoinAllSpaces)
            record(String(localized: "Took \(kind.title) off all Spaces.", comment: "Spaces Lab journal line."))
        }
        refreshPresence()
    }

    func refreshPresence() {
        var updated: [WidgetKind: SpacePresence] = [:]
        for (kind, controller) in windows {
            updated[kind] = controller.presence
        }
        for (kind, now) in updated where presence[kind] != nil && presence[kind] != now {
            record(String(
                localized: "\(kind.title) is now \(now.title.localizedLowercase).",
                comment: "Spaces Lab journal line. The second argument says where the window is."
            ))
        }
        presence = updated
    }

    private func activeSpaceDidChange() async {
        refreshPresence()
        await updateAttentionPanelVisibility()
        let inView = board.detachedWidgets.filter { presence[$0]?.isInView == true }.map(\.title)
        if inView.isEmpty {
            record(String(localized: "The active Space changed. No widget is on it.", comment: "Spaces Lab journal line."))
        } else {
            record(String(
                localized: "The active Space changed. On it: \(inView.formatted(.list(type: .and))).",
                comment: "Spaces Lab journal line. The argument lists widget names."
            ))
        }
    }

    // MARK: Relaunch

    /// Called by `WidgetWindowRestoration` when macOS restores a widget window at launch.
    func windowToRestore(identifier: NSUserInterfaceItemIdentifier) -> NSWindow? {
        guard let kind = WidgetWindowController.kind(for: identifier),
              board.placement(of: kind) == .detached
        else { return nil }
        if let existing = windows[kind]?.window {
            return existing
        }
        let controller = makeWindow(for: kind)
        controller.placeWindow { controller.window?.frame ?? .zero }
        record(String(localized: "macOS restored the \(kind.title) window.", comment: "Spaces Lab journal line."))
        return controller.window
    }

    /// Opens the windows of detached widgets that macOS did not restore. They come back with their
    /// frame, on the active Space: without restoration, nothing knows which Space they were on.
    func reopenWindowsNotRestored() {
        for kind in board.detachedWidgets where windows[kind] == nil {
            let controller = makeWindow(for: kind)
            controller.placeWindow {
                WindowFrameFitter.fit(
                    CGRect(origin: .zero, size: WidgetWindowController.defaultSize),
                    into: NSScreen.screens.map(\.visibleFrame)
                )
            }
            controller.showWindow(nil)
            record(String(
                localized: "Reopened the \(kind.title) window on this Space: macOS did not restore it.",
                comment: "Spaces Lab journal line."
            ))
        }
        refreshPresence()
    }

    // MARK: Attention panel

    func setAttentionPanelShown(_ isShown: Bool) {
        if isShown {
            let panel = attentionPanel ?? LabAttentionPanelController(lab: self)
            attentionPanel = panel
            panel.showWindow(nil)
        } else {
            attentionPanel?.close()
        }
        isAttentionPanelShown = isShown
    }

    func attentionPanelDidClose() {
        isAttentionPanelShown = false
    }

    private func updateAttentionPanelVisibility() async {
        guard isAttentionPanelShown, let panel = attentionPanel?.window else { return }
        guard hidesAttentionPanelOverFullScreen else {
            panel.orderFrontRegardless()
            return
        }
        // Workaround: the window list can lag behind the Space change notification by a moment, so
        // the check runs once at once and once a little later.
        for attempt in 0..<2 {
            if attempt > 0 {
                try? await Task.sleep(for: .milliseconds(300))
            }
            let isFullScreen = FullScreenSpaceDetector.isFullScreenSpace(
                windows: OnScreenWindow.activeSpace(),
                displays: OnScreenWindow.displayBounds(),
                excludingProcessID: ProcessInfo.processInfo.processIdentifier
            )
            if isFullScreen, panel.isVisible {
                panel.orderOut(nil)
                record(String(localized: "Hid the attention panel: another app is in full screen.", comment: "Spaces Lab journal line."))
            } else if isFullScreen == false, panel.isVisible == false {
                panel.orderFrontRegardless()
                record(String(localized: "Showed the attention panel again.", comment: "Spaces Lab journal line."))
            }
        }
    }

    // MARK: Private

    private func makeWindow(for kind: WidgetKind) -> WidgetWindowController {
        let controller = WidgetWindowController(kind: kind, lab: self)
        windows[kind] = controller
        return controller
    }

    private func saveBoard() {
        do {
            defaults.set(try JSONEncoder().encode(board), forKey: Self.boardKey)
        } catch {
            Self.logger.error("Could not save the widget board: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func record(_ message: String) {
        Self.logger.info("\(message, privacy: .public)")
        events.insert(SpacesLabEvent(date: .now, message: message), at: 0)
        if events.count > Self.maximumEvents {
            events.removeLast(events.count - Self.maximumEvents)
        }
    }
}
