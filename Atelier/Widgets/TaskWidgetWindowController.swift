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

    static let defaultContentSize = CGSize(width: 560, height: 640)
    private static let minimumContentSize = CGSize(width: 380, height: 320)

    init(key: WidgetKey, title: String, library: TaskLibrary, events: Events) {
        self.key = key
        self.events = events
        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: Self.defaultContentSize),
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
        window.setContentSize(Self.defaultContentSize)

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
    /// none. The frame is then reported, so that a first detach saves it too.
    func place(saved: WidgetFrame?, fallback: () -> CGRect) {
        guard let window else { return }
        let screens = NSScreen.screens.map(\.visibleFrame)
        if let saved, saved.isUsable {
            window.setFrame(WindowFrameFitter.fit(saved.rect, into: screens), display: false)
        } else {
            window.setFrame(fallback(), display: false)
        }
        reportFrame()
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

    private func reportFrame() {
        guard let window, window.isMiniaturized == false else { return }
        events.frameChanged(key, WidgetFrame(window.frame))
    }

    // MARK: NSWindowDelegate

    func windowWillClose(_ notification: Notification) {
        guard isClosingForAttach == false else { return }
        events.closedByUser(key)
    }

    func windowDidMove(_ notification: Notification) {
        reportFrame()
    }

    func windowDidResize(_ notification: Notification) {
        guard window?.inLiveResize == false else { return }
        reportFrame()
    }

    func windowDidEndLiveResize(_ notification: Notification) {
        reportFrame()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        events.keyChanged(key, true)
    }

    func windowDidResignKey(_ notification: Notification) {
        events.keyChanged(key, false)
    }
}
