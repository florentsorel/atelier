import AtelierCore
import SwiftUI

/// The setup of the first launch, in two steps: the project folders, then the agents. It can
/// be skipped, and opened again from Settings or the app menu. At first launch, Later (and
/// Escape) only closes it: it shows again at the next launch until the user skips or finishes it.
struct SetupSheet: View {
    @Bindable var settings: AppSettings
    let agents: AgentDirectory

    @Environment(\.dismiss) private var dismiss
    @State private var step = SetupStep.projects
    @State private var isReopened: Bool

    init(settings: AppSettings, agents: AgentDirectory) {
        self.settings = settings
        self.agents = agents
        _isReopened = State(initialValue: settings.isSetupDone)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Form {
                switch step {
                case .projects: ProjectFoldersSection(settings: settings)
                case .agents: AgentList(directory: agents, settings: settings)
                }
            }
            .formStyle(.grouped)
            Divider()
            footer
        }
        .frame(width: 600, height: 520)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Step \(step.rawValue + 1) of \(SetupStep.allCases.count)", comment: "Setup progress, such as “Step 1 of 2”.")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text(title)
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(explanation)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 4)
    }

    private var footer: some View {
        HStack {
            if isReopened {
                Button(String(localized: "Close", comment: "Closes the setup opened again from Settings.")) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            } else {
                Button(String(localized: "Skip Setup", comment: "Closes the setup; it stays in Settings.")) {
                    finish()
                }
                .help(String(localized: "You can come back to it from Settings › General.", comment: "Tooltip of the Skip Setup button."))
                Button(String(localized: "Later", comment: "Closes the first-launch setup; it shows again at the next launch.")) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                .help(String(localized: "Shows the setup again at the next launch.", comment: "Tooltip of the Later button of the first-launch setup."))
            }
            Spacer()
            if let previous = step.previous {
                Button(String(localized: "Back", comment: "Goes to the previous setup step.")) {
                    step = previous
                }
            }
            if let next = step.next {
                Button(String(localized: "Continue", comment: "Goes to the next setup step.")) {
                    step = next
                }
                .keyboardShortcut(.defaultAction)
            } else {
                Button(String(localized: "Done", comment: "Ends the setup.")) {
                    finish()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
    }

    private var title: String {
        switch step {
        case .projects: String(localized: "Choose Your Projects", comment: "Title of the first setup step.")
        case .agents: String(localized: "Check Your Agents", comment: "Title of the second setup step.")
        }
    }

    private var explanation: String {
        switch step {
        case .projects:
            String(localized: "Add the folders of the Git projects your agents work on. You can change them later in Settings.", comment: "Explanation of the first setup step.")
        case .agents:
            String(localized: "Atelier looks for each agent’s command in your login shell’s PATH and asks it whether it is signed in.", comment: "Explanation of the second setup step.")
        }
    }

    private func finish() {
        settings.isSetupDone = true
        dismiss()
    }
}
