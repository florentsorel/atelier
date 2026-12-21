import AppKit
import AtelierCore
import Observation
import os

/// The windows of detached widgets. The tasks' widget boards say which widgets are detached;
/// this keeps one window open for each, and closes the windows of widgets that were attached
/// again or whose task was archived, whoever changed the board.
@Observable
final class WidgetWindows {
    /// The task of the detached widget the user is in, if any. The Task and Widget menus act
    /// on it rather than on the main window's selection.
    private(set) var keyTaskID: TaskID?

    @ObservationIgnored private let library: TaskLibrary
    @ObservationIgnored private var controllers: [WidgetKey: TaskWidgetWindowController] = [:]
    @ObservationIgnored private var isTerminating = false
    @ObservationIgnored private var hasStarted = false
    /// Where a widget's first window opens from: the main window, when it exists.
    @ObservationIgnored var anchorFrame: () -> CGRect? = { nil }

    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "WidgetWindows")

    init(library: TaskLibrary) {
        self.library = library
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

    /// AppKit closes every window when the app quits. Those closes keep the widgets detached, so
    /// that they come back in their own windows at the next launch.
    func appWillTerminate() {
        isTerminating = true
    }

    // MARK: Following the boards

    /// The windows the boards ask for, with their titles, read under observation so that any
    /// change of a board, a name or the task list runs `reconcile` again.
    private func followBoards() {
        let wanted = withObservationTracking {
            wantedWindows()
        } onChange: { [weak self] in
            Task { @MainActor in self?.followBoards() }
        }
        apply(wanted, bringingForward: nil)
    }

    private func reconcile(bringingForward key: WidgetKey? = nil) {
        apply(wantedWindows(), bringingForward: key)
    }

    private func wantedWindows() -> [WidgetKey: String] {
        var wanted: [WidgetKey: String] = [:]
        for (task, kind) in library.detachedWidgets {
            wanted[WidgetKey(taskID: task.id, kind: kind)] = String(
                localized: "\(task.name) · \(kind.title)",
                comment: "Title of a detached widget window: the task name, then the widget kind."
            )
        }
        return wanted
    }

    private func apply(_ wanted: [WidgetKey: String], bringingForward key: WidgetKey?) {
        guard isTerminating == false else { return }
        for (existing, controller) in controllers where wanted[existing] == nil {
            controllers[existing] = nil
            controller.closeForAttach()
            if keyTaskID == existing.taskID {
                keyTaskID = nil
            }
        }
        for (wantedKey, title) in wanted.sorted(by: { $0.value < $1.value }) {
            if let controller = controllers[wantedKey] {
                controller.setTitle(title)
            } else {
                open(wantedKey, title: title, activates: wantedKey == key)
            }
        }
        if let key, let controller = controllers[key] {
            controller.bringForward()
        }
    }

    private func open(_ key: WidgetKey, title: String, activates: Bool) {
        let controller = TaskWidgetWindowController(key: key, title: title, library: library, events: events)
        controllers[key] = controller
        let step = controllers.count
        controller.place(saved: library.task(key.taskID)?.widgets.frame(of: key.kind)) {
            let screens = NSScreen.screens.map(\.visibleFrame)
            let anchor = anchorFrame() ?? NSScreen.main?.visibleFrame ?? .zero
            let size = controller.window?.frame.size ?? TaskWidgetWindowController.defaultContentSize
            return WindowFrameFitter.cascade(size: size, from: anchor, step: step, in: screens)
        }
        if activates {
            controller.bringForward()
        } else {
            controller.window?.orderFront(nil)
        }
        Self.logger.info("Opened the \(key.kind.rawValue, privacy: .public) window of task \(key.taskID, privacy: .public)")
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
        if keyTaskID == key.taskID {
            keyTaskID = nil
        }
        library.attach(key.taskID, key.kind)
    }

    private func keyChanged(_ key: WidgetKey, isKey: Bool) {
        if isKey {
            keyTaskID = key.taskID
        } else if keyTaskID == key.taskID {
            keyTaskID = nil
        }
    }
}
