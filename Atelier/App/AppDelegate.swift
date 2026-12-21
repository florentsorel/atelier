import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    let library = TaskLibrary()

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        SpacesLab.shared.reopenWindowsNotRestored()
        VoiceLab.shared.registerSavedShortcut()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        SpacesLab.shared.appWillTerminate()
        // The app waits for launches in progress, the agents' exit and the last writes, so
        // that no task is left with an unsaved worktree, a running agent or a lost change.
        Task {
            await library.prepareForQuit()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
