import SwiftUI

/// The app menu's way back to the first-launch setup, below Settings.
struct SetupCommands: Commands {
    let navigator: TaskNavigator

    var body: some Commands {
        CommandGroup(before: .systemServices) {
            Button(String(localized: "Set Up Atelier…", comment: "App menu item that opens the first-launch setup again.")) {
                navigator.showSetup()
            }
            .disabled(navigator.isPresentingSomething)
        }
    }
}
