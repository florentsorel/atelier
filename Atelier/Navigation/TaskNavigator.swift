import AppKit
import AtelierCore
import SwiftUI
import os

/// Takes the user to a task from anywhere: its agent comes forward, in its own window when it
/// is detached and in the main window otherwise, and macOS switches to the Space that window is
/// on. The main window selects the task either way.
final class TaskNavigator {
    private let library: TaskLibrary
    private let mainWindow: MainWindowState
    private let widgets: WidgetWindows

    /// The main window while it exists, reported by the window itself.
    weak var window: NSWindow?
    /// Opens the main window after the user closed it. SwiftUI gives this action to views
    /// only, so they hand it over when they appear.
    var openWindow: OpenWindowAction?

    static let mainWindowID = "main"
    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "TaskNavigator")

    init(library: TaskLibrary, mainWindow: MainWindowState, widgets: WidgetWindows) {
        self.library = library
        self.mainWindow = mainWindow
        self.widgets = widgets
    }

    func perform(_ action: GlobalShortcut.Action) {
        switch action {
        case .nextWaitingTask: showNextWaitingTask()
        case .task(let number): showTask(number: number)
        case .overview: showOverview()
        case .newUpcomingTask: newUpcomingTask()
        }
    }

    /// The plan's "go to a task" brings the task's agent widget forward: in its own window when
    /// it is detached, which can switch Space, and in the main window otherwise.
    func show(_ id: TaskID) {
        library.selection = id
        if library.isDetached(id, .agent), widgets.bringForward(id, .agent) {
            return
        }
        bringMainWindowForward()
    }

    /// Shows the task's terminal and gives it the keyboard: in its own window when it is
    /// detached, in the main window otherwise. A task without a terminal gets one, docked.
    func showTerminal(_ id: TaskID) {
        guard library.canShowTerminal(id), let session = library.openTerminal(for: id) else {
            NSSound.beep()
            return
        }
        library.addTerminal(id)
        library.selection = id
        if library.isDetached(id, .terminal) == false || widgets.bringForward(id, .terminal) == false {
            bringMainWindowForward()
        }
        session.focus()
    }

    /// Ends the task's terminal, after asking when a command runs in it, in front of the
    /// shell or in the background.
    func closeTerminal(_ id: TaskID) {
        Task {
            let jobs = await library.terminals.existing(id)?.jobs() ?? []
            if jobs.isEmpty == false {
                let alert = NSAlert()
                alert.messageText = String(localized: "Close the Terminal?", comment: "Title of the confirmation shown before closing a terminal that runs a command.")
                alert.informativeText = String(localized: "Closing it stops \(jobs.map(\.summary).formatted(.list(type: .and))).", comment: "Message of the confirmation shown before closing a terminal that runs commands. The argument lists them, such as npm and sleep in the background.")
                alert.addButton(withTitle: String(localized: "Close Terminal", comment: "Confirms closing a terminal that runs a command."))
                alert.addButton(withTitle: String(localized: "Cancel", comment: "Cancels closing a terminal."))
                guard alert.runModal() == .alertFirstButtonReturn else { return }
            }
            await library.closeTerminal(id)
        }
    }

    /// From another app, the head of the queue: the task that waits the most. From the main
    /// window, its sheet or a detached widget, the task after the one in view, so that pressing
    /// again walks the queue.
    func showNextWaitingTask() {
        let queue = AttentionQueue(from: library.visibleTasks)
        guard let next = queue.next(after: taskInView) else {
            NSSound.beep()
            return
        }
        show(next.id)
    }

    func showTask(number: Int) {
        guard let task = TaskNumbers(library.visibleTasks).task(number: number) else {
            NSSound.beep()
            return
        }
        show(task.id)
    }

    /// The main window with its sidebar open, every task in view.
    func showOverview() {
        mainWindow.columnVisibility = .all
        bringMainWindowForward()
    }

    /// The New Task sheet makes an upcoming task: nothing runs until the user launches it.
    /// While the main window shows a sheet or an alert, the user finishes that first.
    func newUpcomingTask() {
        bringMainWindowForward()
        guard library.isStoreAvailable, isPresentingSomething == false else { return }
        mainWindow.isCreatingTask = true
    }

    /// The setup shows on the main window, which Settings or the app menu bring forward.
    func showSetup() {
        bringMainWindowForward()
        guard isPresentingSomething == false else { return }
        mainWindow.isShowingSetup = true
    }

    /// The archive confirmation shows in the main window, which may be closed, behind a
    /// detached widget or on another Space when the Task menu asks for it.
    func confirmArchive(_ id: TaskID) {
        guard library.canArchive(id) else { return }
        bringMainWindowForward()
        guard isPresentingSomething == false else { return }
        mainWindow.taskToArchive = id
    }

    /// Alerts show in the main window too, and a save can fail while the user is in a
    /// detached widget: the main window comes forward with the alert.
    func followAlerts() {
        let isAlerting = withObservationTracking {
            library.alert != nil
        } onChange: { [weak self] in
            Task { @MainActor in self?.followAlerts() }
        }
        if isAlerting {
            bringMainWindowForward()
        }
    }

    /// The task the user is looking at in Atelier, or nil when Atelier is not active.
    private var taskInView: TaskID? {
        guard NSApp.isActive else { return nil }
        if let id = widgets.keyTaskID {
            return id
        }
        let isInMainWindow = window?.isKeyWindow == true || window?.attachedSheet?.isKeyWindow == true
        return isInMainWindow ? library.selection : nil
    }

    /// The main window shows a sheet, a confirmation or an alert, which the user finishes first.
    var isPresentingSomething: Bool {
        mainWindow.isCreatingTask
            || mainWindow.isShowingSetup
            || mainWindow.taskToArchive != nil
            || library.alert != nil
            || window?.attachedSheet != nil
    }

    func bringMainWindowForward() {
        NSApp.activate()
        if let window, window.isVisible || window.isMiniaturized {
            if window.isMiniaturized {
                window.deminiaturize(nil)
            }
            window.makeKeyAndOrderFront(nil)
        } else if let openWindow {
            openWindow(id: Self.mainWindowID)
        } else {
            Self.logger.error("The main window is closed and no view gave a way to open it.")
        }
    }
}
