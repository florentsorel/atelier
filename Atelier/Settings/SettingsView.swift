import SwiftUI

/// The Settings window, with the standard tabs.
struct SettingsView: View {
    let settings: AppSettings
    let agents: AgentDirectory
    let globalShortcuts: GlobalShortcuts
    let navigator: TaskNavigator

    var body: some View {
        TabView {
            Tab {
                GeneralSettingsTab(settings: settings, navigator: navigator)
            } label: {
                Label {
                    Text("General", comment: "Settings tab.")
                } icon: {
                    Image(systemName: "gearshape")
                }
            }
            Tab {
                AgentsSettingsTab(directory: agents, settings: settings)
            } label: {
                Label {
                    Text("Agents", comment: "Settings tab.")
                } icon: {
                    Image(systemName: "sparkles")
                }
            }
            Tab {
                ShortcutsSettingsTab(settings: settings, globalShortcuts: globalShortcuts)
            } label: {
                Label {
                    Text("Shortcuts", comment: "Settings tab.")
                } icon: {
                    Image(systemName: "keyboard")
                }
            }
        }
        .frame(width: 600, height: 560)
    }
}
