import SwiftUI

@main
struct AtelierApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @State private var mainWindow = MainWindowState()

    var body: some Scene {
        Window("Atelier", id: "main") {
            MainWindow(library: appDelegate.library, window: mainWindow)
                .frame(minWidth: 800, minHeight: 500)
        }
        .defaultSize(width: 1100, height: 720)
        .defaultPosition(.center)
        .commands {
            SidebarCommands()
            TaskCommands(library: appDelegate.library, window: mainWindow)
        }

        Window("Session Lab", id: "session-lab") {
            SessionLabWindow()
                .frame(minWidth: 560, minHeight: 420)
        }
        .defaultSize(width: 760, height: 640)

        Window("Spaces Lab", id: SpacesLab.labWindowID) {
            SpacesLabWindow()
                .frame(minWidth: 520, minHeight: 480)
        }
        .defaultSize(width: 620, height: 720)

        Window("Voice Lab", id: "voice-lab") {
            VoiceLabWindow()
                .frame(minWidth: 520, minHeight: 480)
        }
        .defaultSize(width: 620, height: 760)
    }
}
