import AppKit
import AtelierCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = AppSettings.shared
    let agents = AgentDirectory()
    let library = TaskLibrary()
    let mainWindow = MainWindowState()
    let shortcuts = GlobalShortcuts()
    let widgets: WidgetWindows
    let navigator: TaskNavigator
    let attentionPanel: AttentionPanel

    override init() {
        let widgets = WidgetWindows(library: library)
        self.widgets = widgets
        let navigator = TaskNavigator(library: library, mainWindow: mainWindow, widgets: widgets)
        self.navigator = navigator
        widgets.anchorFrame = { [weak navigator] in navigator?.window?.frame }
        attentionPanel = AttentionPanel { [library, shortcuts] in
            AttentionPanelView(library: library, navigator: navigator, shortcuts: shortcuts)
        }
        super.init()
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            await library.load()
            widgets.start()
        }
        navigator.followAlerts()
        shortcuts.register { [navigator] action in navigator.perform(action) }
        attentionPanel.restore()
        SpacesLab.shared.reopenWindowsNotRestored()
        VoiceLab.shared.registerSavedShortcut()
    }

    /// The attention panel, the menu bar item and the global shortcuts keep working without
    /// the main window.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        Task {
            guard await confirmQuitWithRunningCommands() else {
                sender.reply(toApplicationShouldTerminate: false)
                return
            }
            SpacesLab.shared.appWillTerminate()
            attentionPanel.appWillTerminate()
            widgets.appWillTerminate()
            // The app waits for launches in progress, the agents' exit, the shells' end and
            // the last writes, so that no task is left with an unsaved worktree, a running
            // agent or process, or a lost change.
            await library.prepareForQuit()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    /// Quitting ends every terminal. A command the user runs in one, such as a dev server or
    /// a build, would stop with it, so the user decides first.
    private func confirmQuitWithRunningCommands() async -> Bool {
        let running = await library.terminals.runningCommands()
        guard running.isEmpty == false else { return true }
        let descriptions = running.map { id, job in
            String(localized: "\(job.displayName) in \(library.task(id)?.name ?? "")", comment: "A command running in a task's terminal, in the quit confirmation. The arguments are the command and the task name.")
        }
        let alert = NSAlert()
        alert.messageText = String(localized: "Quit Atelier?", comment: "Title of the confirmation shown before quitting while commands run in terminals.")
        alert.informativeText = String(
            localized: "Quitting stops what runs in the terminals: \(descriptions.formatted(.list(type: .and))).",
            comment: "Message of the quit confirmation. The argument lists the running commands and their tasks."
        )
        alert.addButton(withTitle: String(localized: "Quit", comment: "Confirms quitting while commands run in terminals."))
        alert.addButton(withTitle: String(localized: "Cancel", comment: "Cancels quitting."))
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }
}
