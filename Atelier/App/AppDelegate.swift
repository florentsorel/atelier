import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        SpacesLab.shared.reopenWindowsNotRestored()
        VoiceLab.shared.registerSavedShortcut()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        SpacesLab.shared.appWillTerminate()
        return .terminateNow
    }
}
