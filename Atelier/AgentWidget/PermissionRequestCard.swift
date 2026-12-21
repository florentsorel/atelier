import AtelierCore
import SwiftUI

/// A permission request with the exact action the agent wants to run. It is only
/// answered by a click on screen.
struct PermissionRequestCard: View {
    let request: PermissionRequest
    let answer: (_ allow: Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                AgentStateBadge(state: .permission)
                Text(request.toolName)
                    .font(.headline)
                Spacer()
            }
            if let description = request.description {
                Text(description)
                    .foregroundStyle(.secondary)
            }
            Text(request.exactAction)
                .font(.body.monospaced())
                .textSelection(.enabled)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.background, in: .rect(cornerRadius: 6))
            HStack {
                Spacer()
                Button("Deny") { answer(false) }
                Button("Allow") { answer(true) }
            }
        }
        .padding(12)
        .background(Color(.stateWaitBackground), in: .rect(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color(.stateWait), lineWidth: 1)
        }
        .accessibilityElement(children: .contain)
    }
}
