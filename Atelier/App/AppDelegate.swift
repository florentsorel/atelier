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
        guard library.hasRunningSessions else { return .terminateNow }
        // Quitting ends the agents at the user's request, so their tasks go to review rather
        // than failing. The app waits until their new state is saved.
        Task {
            await library.stopAllSessions()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
