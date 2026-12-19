import SwiftUI

@main
struct AtelierApp: App {
    var body: some Scene {
        Window("Atelier", id: "main") {
            MainWindow()
                .frame(minWidth: 800, minHeight: 500)
        }
        .defaultSize(width: 1100, height: 720)
        .defaultPosition(.center)
        .commands {
            SidebarCommands()
        }

        Window("Session Lab", id: "session-lab") {
            SessionLabWindow()
                .frame(minWidth: 560, minHeight: 420)
        }
        .defaultSize(width: 760, height: 640)
    }
}
