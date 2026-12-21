import SwiftUI

@main
struct AtelierApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        Window("Atelier", id: TaskNavigator.mainWindowID) {
            MainWindow(
                library: appDelegate.library,
                window: appDelegate.mainWindow,
                navigator: appDelegate.navigator,
                shortcuts: appDelegate.shortcuts,
                widgets: appDelegate.widgets,
                settings: appDelegate.settings,
                agents: appDelegate.agents
            )
                .frame(minWidth: 800, minHeight: 500)
        }
        .defaultSize(width: 1100, height: 720)
        .defaultPosition(.center)
        .commands {
            SidebarCommands()
            SetupCommands(navigator: appDelegate.navigator)
            TaskCommands(library: appDelegate.library, widgets: appDelegate.widgets, navigator: appDelegate.navigator)
            WidgetCommands(library: appDelegate.library, widgets: appDelegate.widgets)
            TerminalCommands(library: appDelegate.library, widgets: appDelegate.widgets, navigator: appDelegate.navigator)
            GoCommands(
                library: appDelegate.library,
                navigator: appDelegate.navigator,
                panel: appDelegate.attentionPanel,
                shortcuts: appDelegate.shortcuts
            )
        }

        Settings {
            SettingsView(
                settings: appDelegate.settings,
                agents: appDelegate.agents,
                globalShortcuts: appDelegate.shortcuts,
                navigator: appDelegate.navigator
            )
        }

        MenuBarExtra {
            AttentionMenu(
                library: appDelegate.library,
                navigator: appDelegate.navigator,
                panel: appDelegate.attentionPanel,
                shortcuts: appDelegate.shortcuts
            )
        } label: {
            AttentionMenuLabel(library: appDelegate.library, navigator: appDelegate.navigator)
        }
        .menuBarExtraStyle(.menu)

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
