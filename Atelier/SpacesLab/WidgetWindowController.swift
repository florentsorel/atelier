import AppKit
import AtelierCore
import SwiftUI

/// The window of one detached widget: a standard titled window, restorable, that remembers its
/// frame, with a button in its title bar to attach the widget again.
final class WidgetWindowController: NSWindowController, NSWindowDelegate {
    let kind: WidgetKind
    private weak var lab: SpacesLab?
    /// Set while the app closes the window itself, so that `windowWillClose` tells it from the user's close.
    private var isClosingForAttach = false

    static let defaultSize = CGSize(width: 420, height: 300)

    init(kind: WidgetKind, lab: SpacesLab) {
        self.kind = kind
        self.lab = lab
        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: Self.defaultSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = String(
            localized: "lab · \(kind.title)",
            comment: "Title of a detached widget window: the task name, then the widget kind."
        )
        window.identifier = Self.identifier(for: kind)
        window.isReleasedWhenClosed = false
        window.isRestorable = true
        window.restorationClass = WidgetWindowRestoration.self
        window.tabbingMode = .disallowed
        window.contentMinSize = CGSize(width: 280, height: 200)

        let content = NSHostingController(rootView: PlaceholderPane(kind: kind))
        content.sizingOptions = []
        window.contentViewController = content
        window.setContentSize(Self.defaultSize)

        super.init(window: window)
        window.delegate = self
        window.addTitlebarAccessoryViewController(makeAttachAccessory())
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    static func identifier(for kind: WidgetKind) -> NSUserInterfaceItemIdentifier {
        NSUserInterfaceItemIdentifier("widget.\(kind.rawValue)")
    }

    static func kind(for identifier: NSUserInterfaceItemIdentifier) -> WidgetKind? {
        let prefix = "widget."
        guard identifier.rawValue.hasPrefix(prefix) else { return nil }
        return WidgetKind(rawValue: String(identifier.rawValue.dropFirst(prefix.count)))
    }

    /// Restores the frame saved under the widget's name, or places the window by `fallback`.
    /// The frame is saved again whenever the window moves or resizes.
    func placeWindow(fallback: () -> CGRect) {
        guard let window else { return }
        let name = "Widget.\(kind.rawValue)"
        if window.setFrameUsingName(name) == false {
            window.setFrame(fallback(), display: false)
        }
        window.setFrameAutosaveName(name)
    }

    var presence: SpacePresence {
        guard let window else { return .hidden }
        return SpacePresence(
            isVisible: window.isVisible,
            isMiniaturized: window.isMiniaturized,
            isOnActiveSpace: window.isOnActiveSpace,
            joinsAllSpaces: window.collectionBehavior.contains(.canJoinAllSpaces)
        )
    }

    private func makeAttachAccessory() -> NSTitlebarAccessoryViewController {
        let title = String(localized: "Attach", comment: "Button that puts a detached widget back in its task window.")
        let button = NSButton(
            image: NSImage(systemSymbolName: "arrow.down.right.and.arrow.up.left", accessibilityDescription: title) ?? NSImage(),
            target: self,
            action: #selector(attachFromTitleBar)
        )
        button.isBordered = false
        button.toolTip = String(localized: "Attach to the Lab Window", comment: "Help tag of the button that attaches a widget.")
        button.setAccessibilityLabel(title)
        button.translatesAutoresizingMaskIntoConstraints = false

        let container = NSView(frame: CGRect(x: 0, y: 0, width: 36, height: 28))
        container.addSubview(button)
        NSLayoutConstraint.activate([
            button.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            button.centerYAnchor.constraint(equalTo: container.centerYAnchor),
        ])

        let accessory = NSTitlebarAccessoryViewController()
        accessory.layoutAttribute = .trailing
        accessory.view = container
        return accessory
    }

    @objc private func attachFromTitleBar() {
        lab?.attach(kind)
    }

    func closeForAttach() {
        isClosingForAttach = true
        window?.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard isClosingForAttach == false else { return }
        lab?.widgetWindowClosedByUser(kind)
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        lab?.refreshPresence()
    }

    func windowDidMiniaturize(_ notification: Notification) {
        lab?.refreshPresence()
    }

    func windowDidDeminiaturize(_ notification: Notification) {
        lab?.refreshPresence()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        lab?.refreshPresence()
    }
}
