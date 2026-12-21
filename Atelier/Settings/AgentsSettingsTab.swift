import SwiftUI

/// Settings › Agents: the agents found on this Mac and the default one.
struct AgentsSettingsTab: View {
    let directory: AgentDirectory
    @Bindable var settings: AppSettings

    var body: some View {
        Form {
            AgentList(directory: directory, settings: settings)
        }
        .formStyle(.grouped)
    }
}
