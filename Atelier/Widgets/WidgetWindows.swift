import AppKit
import AtelierCore
import Observation
import os

/// The windows of detached widgets. The tasks' widget boards say which widgets are detached
/// (`WidgetWindowPlan`); this keeps one window open for each, and closes the windows of widgets
/// that were attached again or whose task was archived, whoever changed the board.
@Observable
final class WidgetWindows {
    /// The detached widget the user is in, if any.
    private(set) var keyWidget: WidgetKey?

    @ObservationIgnored private let library: TaskLibrary
    @ObservationIgnored private var controllers: [WidgetKey: TaskWidgetWindowController] = [:]
    @ObservationIgnored private var lastOpened: WidgetKey?
    @ObservationIgnored private var isTerminating = false
    @ObservationIgnored private var hasStarted = false
    /// Where a widget's first window opens from when no other widget window is open: the main
    /// window, when it exists.
    @ObservationIgnored var anchorFrame: () -> CGRect? = { nil }

    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "WidgetWindows")

    init(library: TaskLibrary) {
        self.library = library
    }

    /// The task of the detached widget the user is in. The Task and Widget menus act on it
    /// rather than on the main window's selection.
    var keyTaskID: TaskID? {
        keyWidget?.taskID
    }

    /// Opens the windows of the widgets the store says are detached, and follows the boards
    /// from then on. Before the tasks are loaded there is nothing to open.
    func start() {
        guard hasStarted == false else { return }
        hasStarted = true
        followBoards()
    }

    // MARK: Actions

    func detach(_ id: TaskID, _ kind: WidgetKind) {
        library.detach(id, kind)
        reconcile(bringingForward: WidgetKey(taskID: id, kind: kind))
    }

    func attach(_ id: TaskID, _ kind: WidgetKind) {
        library.attach(id, kind)
        reconcile()
    }

    /// Brings the widget's window forward and returns whether it has one.
    @discardableResult
    func bringForward(_ id: TaskID, _ kind: WidgetKind) -> Bool {
        guard let controller = controllers[WidgetKey(taskID: id, kind: kind)] else { return false }
        controller.bringForward()
        return true
    }

    func hasWindow(_ id: TaskID, _ kind: WidgetKind) -> Bool {
        controllers[WidgetKey(taskID: id, kind: kind)] != nil
    }

    /// Saves the frames still waiting to be saved, before the app waits for its last writes.
    /// The app then waits for its agents before it quits: a widget window closed during that
    /// wait keeps its widget detached, so that it comes back in its own window at the next
    /// launch, and boards that change meanwhile open no window.
    func appWillTerminate() {
        for controller in controllers.values {
            controller.saveFrameNow()
        }
        isTerminating = true
    }

    // MARK: Following the boards

    /// Reads the tasks under observation, so that any change of a board, a name or the task
    /// list applies the plan again.
    private func followBoards() {
        let tasks = withObservationTracking {
            library.tasks
        } onChange: { [weak self] in
            Task { @MainActor in self?.followBoards() }
        }
        apply(tasks: tasks, bringingForward: nil)
    }

    private func reconcile(bringingForward key: WidgetKey? = nil) {
        apply(tasks: library.tasks, bringingForward: key)
    }

    private func apply(tasks: [AtelierTask], bringingForward key: WidgetKey?) {
        guard isTerminating == false else { return }
        let plan = WidgetWindowPlan(tasks: tasks, open: Set(controllers.keys))
        for closing in plan.toClose {
            guard let controller = controllers.removeValue(forKey: closing) else { continue }
            controller.closeForAttach()
            if keyWidget == closing {
                keyWidget = nil
            }
        }
        let names = Dictionary(tasks.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        for kept in plan.toKeep {
            controllers[kept]?.setTitle(title(of: kept, names: names))
        }
        for opening in plan.toOpen {
            open(opening, title: title(of: opening, names: names), ordersFront: opening != key)
        }
        if let key, let controller = controllers[key] {
            controller.bringForward()
        }
    }

    private func title(of key: WidgetKey, names: [TaskID: String]) -> String {
        let name = names[key.taskID] ?? ""
        return String(
            localized: "\(name) · \(key.kind.title)",
            comment: "Title of a detached widget window: the task name, then the widget kind."
        )
    }

    private func open(_ key: WidgetKey, title: String, ordersFront: Bool) {
        let anchor = cascadeAnchor
        let controller = TaskWidgetWindowController(key: key, title: title, library: library, events: events)
        controllers[key] = controller
        lastOpened = key
        controller.place(saved: library.task(key.taskID)?.widgets.frame(of: key.kind)) {
            let screens = NSScreen.screens.map(\.visibleFrame)
            let size = controller.window?.frame.size ?? TaskWidgetWindowController.defaultContentSize(of: key.kind)
            return WindowFrameFitter.cascade(size: size, from: anchor, step: 1, in: screens)
        }
        if ordersFront {
            controller.window?.orderFront(nil)
        }
        Self.logger.info("Opened the \(key.kind.rawValue, privacy: .public) window of task \(key.taskID, privacy: .public)")
    }

    /// A new window without a saved frame opens a step below and to the right of the widget
    /// window the user is in, else of the last one opened, else of the main window, so that it
    /// never covers another exactly.
    private var cascadeAnchor: CGRect {
        let widgetFrame = [keyWidget, lastOpened]
            .compactMap { $0.flatMap { controllers[$0]?.window?.frame } }
            .first
        return widgetFrame ?? anchorFrame() ?? NSScreen.main?.visibleFrame ?? .zero
    }

    private var events: TaskWidgetWindowController.Events {
        TaskWidgetWindowController.Events(
            attach: { [weak self] key in
                self?.attach(key.taskID, key.kind)
            },
            closedByUser: { [weak self] key in
                self?.windowClosedByUser(key)
            },
            frameChanged: { [weak self] key, frame in
                self?.library.setFrame(frame, of: key.kind, for: key.taskID)
            },
            keyChanged: { [weak self] key, isKey in
                self?.keyChanged(key, isKey: isKey)
            }
        )
    }

    /// Closing a widget's window attaches the widget again: the task keeps it, in the main
    /// window, instead of losing it.
    private func windowClosedByUser(_ key: WidgetKey) {
        guard isTerminating == false else { return }
        controllers[key] = nil
        if keyWidget == key {
            keyWidget = nil
        }
        library.attach(key.taskID, key.kind)
    }

    private func keyChanged(_ key: WidgetKey, isKey: Bool) {
        if isKey {
            keyWidget = key
        } else if keyWidget == key {
            keyWidget = nil
        }
    }
}
