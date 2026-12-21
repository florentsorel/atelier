import AppKit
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
        SpacesLab.shared.appWillTerminate()
        attentionPanel.appWillTerminate()
        widgets.appWillTerminate()
        // The app waits for launches in progress, the agents' exit and the last writes, so
        // that no task is left with an unsaved worktree, a running agent or a lost change.
        Task {
            await library.prepareForQuit()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
