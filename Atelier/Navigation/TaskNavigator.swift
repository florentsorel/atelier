import AppKit
import AtelierCore
import SwiftUI
import os

/// Takes the user to a task from anywhere: the main window comes forward with the task
/// selected, and macOS switches to the Space the window is on.
final class TaskNavigator {
    private let library: TaskLibrary
    private let mainWindow: MainWindowState

    /// The main window while it exists, reported by the window itself.
    weak var window: NSWindow?
    /// Opens the main window after the user closed it. SwiftUI gives this action to views
    /// only, so they hand it over when they appear.
    var openWindow: OpenWindowAction?

    static let mainWindowID = "main"
    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "TaskNavigator")

    init(library: TaskLibrary, mainWindow: MainWindowState) {
        self.library = library
        self.mainWindow = mainWindow
    }

    func perform(_ action: GlobalShortcut.Action) {
        switch action {
        case .nextWaitingTask: showNextWaitingTask()
        case .task(let number): showTask(number: number)
        case .overview: showOverview()
        case .newUpcomingTask: newUpcomingTask()
        }
    }

    func show(_ id: TaskID) {
        library.selection = id
        bringMainWindowForward()
    }

    /// From another app, the head of the queue: the task that waits the most. From the main
    /// window or its sheet, the task after the selected one, so that pressing again walks the
    /// queue.
    func showNextWaitingTask() {
        let isLookingAtTask = NSApp.isActive
            && (window?.isKeyWindow == true || window?.attachedSheet?.isKeyWindow == true)
        let queue = AttentionQueue(from: library.visibleTasks)
        guard let next = queue.next(after: isLookingAtTask ? library.selection : nil) else {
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

    private var isPresentingSomething: Bool {
        mainWindow.isCreatingTask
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
