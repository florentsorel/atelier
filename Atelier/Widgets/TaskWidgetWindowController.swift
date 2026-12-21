import AppKit
import AtelierCore
import SwiftUI

/// The window of one detached widget of one task: a standard titled window, named after its
/// task and its kind, with a button in its title bar to attach the widget again.
///
/// It is not restorable: the app reopens detached widgets itself from the store, with their
/// frame. macOS restoration would bring back no more than that, since it does not restore a
/// window's Space either (docs/phase-0/spaces.md).
final class TaskWidgetWindowController: NSWindowController, NSWindowDelegate {
    let key: WidgetKey

    /// What the window reports to `WidgetWindows`.
    struct Events {
        var attach: (WidgetKey) -> Void
        var closedByUser: (WidgetKey) -> Void
        var frameChanged: (WidgetKey, WidgetFrame) -> Void
        var keyChanged: (WidgetKey, Bool) -> Void
    }

    private let events: Events
    /// Set while the app closes the window itself, so that `windowWillClose` tells it from the
    /// user's close.
    private var isClosingForAttach = false
    private var accessoryView: NSView?
    /// The frame the store has, or the one the window was placed at. Only a frame the user
    /// gave the window is saved: a saved frame fitted to the screens of the moment keeps the
    /// stored one, for when a display comes back.
    private var knownFrame: CGRect?
    private var pendingSave: Task<Void, Never>?
    /// From the start of the full screen transition to the end of the way back. The window's
    /// frame is then the screen's, not one the user chose.
    private var isInFullScreen = false

    /// Saving a frame writes the task and redraws what shows it, so a move saves once the
    /// window has stopped for this long.
    private static let saveDelay = Duration.milliseconds(500)

    /// A conversation reads as a column; a terminal wants its 80 columns and more.
    static func defaultContentSize(of kind: WidgetKind) -> CGSize {
        switch kind {
        case .agent, .preview, .diff: CGSize(width: 560, height: 640)
        case .terminal: CGSize(width: 720, height: 460)
        }
    }
    private static let minimumContentSize = CGSize(width: 380, height: 320)

    init(key: WidgetKey, title: String, library: TaskLibrary, events: Events) {
        self.key = key
        self.events = events
        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: Self.defaultContentSize(of: key.kind)),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = title
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.tabbingMode = .disallowed
        window.contentMinSize = Self.minimumContentSize

        let content = NSHostingController(rootView: DetachedWidgetContent(key: key, library: library))
        content.sizingOptions = []
        window.contentViewController = content
        window.setContentSize(Self.defaultContentSize(of: key.kind))

        super.init(window: window)
        window.delegate = self
        window.addTitlebarAccessoryViewController(makeAccessory(library: library))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func setTitle(_ title: String) {
        if window?.title != title {
            window?.title = title
        }
    }

    /// Places the window at its saved frame, kept on a screen, or at `fallback` when there is
    /// none. A widget detached for the first time has no saved frame, so its first frame is
    /// saved.
    func place(saved: WidgetFrame?, fallback: () -> CGRect) {
        guard let window else { return }
        let screens = NSScreen.screens.map(\.visibleFrame)
        if let saved, saved.isUsable {
            window.setFrame(WindowFrameFitter.fit(saved.rect, into: screens), display: false)
            knownFrame = window.frame
        } else {
            window.setFrame(fallback(), display: false)
            saveFrameNow()
        }
    }

    /// Saves the window's frame now if the user changed it.
    func saveFrameNow() {
        pendingSave?.cancel()
        pendingSave = nil
        guard let window, canSaveFrame(of: window), window.frame != knownFrame else { return }
        knownFrame = window.frame
        events.frameChanged(key, WidgetFrame(window.frame))
    }

    /// Brings the window forward. When it is on another Space, macOS switches there.
    func bringForward() {
        guard let window else { return }
        NSApp.activate()
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        window.makeKeyAndOrderFront(nil)
    }

    func closeForAttach() {
        isClosingForAttach = true
        window?.close()
    }

    private func makeAccessory(library: TaskLibrary) -> NSTitlebarAccessoryViewController {
        let accessory = NSTitlebarAccessoryViewController()
        accessory.layoutAttribute = .trailing
        let view = NSHostingView(rootView: DetachedWidgetTitlebarAccessory(
            key: key,
            library: library,
            attach: { [weak self] in
                guard let self else { return }
                events.attach(key)
            },
            onSizeChange: { [weak self] size in
                self?.resizeAccessory(to: size)
            }
        ))
        view.frame = CGRect(origin: .zero, size: view.fittingSize)
        accessoryView = view
        accessory.view = view
        return accessory
    }

    /// A title bar accessory is laid out by its frame, and the state's word changes width.
    private func resizeAccessory(to size: CGSize) {
        guard let accessoryView, accessoryView.frame.size != size else { return }
        accessoryView.setFrameSize(size)
    }

    private func canSaveFrame(of window: NSWindow) -> Bool {
        isInFullScreen == false
            && window.styleMask.contains(.fullScreen) == false
            && window.isMiniaturized == false
    }

    private func saveFrameSoon() {
        guard let window, canSaveFrame(of: window), window.frame != knownFrame else { return }
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            try? await Task.sleep(for: Self.saveDelay)
            guard Task.isCancelled == false else { return }
            self?.saveFrameNow()
        }
    }

    // MARK: NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        saveFrameNow()
        guard isClosingForAttach == false else { return }
        events.closedByUser(key)
    }

    func windowDidMove(_ notification: Notification) {
        saveFrameSoon()
    }

    func windowDidResize(_ notification: Notification) {
        guard window?.inLiveResize == false else { return }
        saveFrameSoon()
    }

    func windowDidEndLiveResize(_ notification: Notification) {
        saveFrameNow()
    }

    func windowWillEnterFullScreen(_ notification: Notification) {
        saveFrameNow()
        isInFullScreen = true
    }

    func windowDidFailToEnterFullScreen(_ window: NSWindow) {
        isInFullScreen = false
    }

    func windowDidExitFullScreen(_ notification: Notification) {
        isInFullScreen = false
        saveFrameSoon()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        events.keyChanged(key, true)
    }

    func windowDidResignKey(_ notification: Notification) {
        events.keyChanged(key, false)
    }
}
