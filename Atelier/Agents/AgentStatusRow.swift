import AtelierCore
import SwiftUI

/// One agent: its name and version, where its command is, whether it is signed in, and what to
/// do next.
struct AgentStatusRow: View {
    let status: AgentStatus

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: status.kind.name)
                    .font(.headline)
                if let version = status.version {
                    Text(verbatim: version)
                        .font(.callout.monospaced())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Label(status.summary, systemImage: status.symbolName)
                    .foregroundStyle(.secondary)
            }
            if let executable = status.executable {
                Text(verbatim: executable.path(percentEncoded: false).abbreviatingHomeFolder)
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            if let advice = status.advice {
                Text((try? AttributedString(markdown: advice)) ?? AttributedString(advice))
                    .settingsFooter()
            }
            if status.kind.canBeDriven == false {
                Text("Atelier cannot drive \(status.kind.name) yet: tasks use Claude Code.", comment: "Under an agent that tasks cannot use yet. The argument is its name.")
                    .settingsFooter()
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}
