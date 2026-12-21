import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let library = TaskLibrary()
    let mainWindow = MainWindowState()
    let shortcuts = GlobalShortcuts()
    let navigator: TaskNavigator
    let attentionPanel: AttentionPanel

    override init() {
        let navigator = TaskNavigator(library: library, mainWindow: mainWindow)
        self.navigator = navigator
        attentionPanel = AttentionPanel { [library, shortcuts] in
            AttentionPanelView(library: library, navigator: navigator, shortcuts: shortcuts)
        }
        super.init()
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task { await library.load() }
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
        // The app waits for launches in progress, the agents' exit and the last writes, so
        // that no task is left with an unsaved worktree, a running agent or a lost change.
        Task {
            await library.prepareForQuit()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
