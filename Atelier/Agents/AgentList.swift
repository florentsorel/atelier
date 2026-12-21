import AtelierCore
import SwiftUI

/// The agents the app looks for, as form rows, with the default agent and Check Again.
struct AgentList: View {
    let directory: AgentDirectory
    @Bindable var settings: AppSettings

    var body: some View {
        Section {
            if directory.statuses.isEmpty {
                HStack {
                    ProgressView()
                        .controlSize(.small)
                    Text("Looking for agents in your login shell’s PATH…", comment: "Shown while the app looks for the agents' commands.")
                        .foregroundStyle(.secondary)
                }
            }
            ForEach(directory.statuses) { status in
                AgentStatusRow(status: status)
            }
        } header: {
            Text("Agents on This Mac", comment: "Section listing the agents found on the Mac.")
        } footer: {
            HStack(alignment: .firstTextBaseline) {
                Text("Atelier runs each agent’s own command, which keeps its own sign-in: a subscription or an API key. Atelier never sees or stores them.", comment: "Footer of the agents section.")
                    .settingsFooter()
                Spacer()
                Button(String(localized: "Check Again", comment: "Button that looks for the agents again.")) {
                    Task { await directory.detect(reloadingEnvironment: true) }
                }
                .disabled(directory.isDetecting)
            }
        }
        Section {
            Picker(selection: defaultAgent) {
                ForEach(AgentKind.allCases, id: \.self) { kind in
                    Text(verbatim: kind.name)
                        .tag(kind)
                        .disabled(kind.canBeDriven == false)
                }
            } label: {
                Text("Default Agent", comment: "Picker of the agent new tasks use.")
            }
            .pickerStyle(.radioGroup)
        } footer: {
            Text("New tasks use this agent. This version drives Claude Code only.", comment: "Footer of the default agent picker.")
                .settingsFooter()
        }
        .task {
            await directory.detectOnce()
        }
    }

    /// Only an agent this version can drive becomes the default, whatever the picker lets through.
    private var defaultAgent: Binding<AgentKind> {
        Binding {
            settings.defaultAgent
        } set: { kind in
            if kind.canBeDriven {
                settings.defaultAgent = kind
            }
        }
    }
}
