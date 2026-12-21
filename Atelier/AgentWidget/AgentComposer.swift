import AtelierCore
import SwiftUI

/// The field to write to the agent, with the buttons that act on its turn.
struct AgentComposer: View {
    @Bindable var conversation: AgentConversation
    let taskName: String

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(
                String(localized: "Message \(taskName)", comment: "Accessibility label of the field to write to a task's agent. The argument is the task name."),
                text: $conversation.draft,
                prompt: Text("Message \(taskName)…", comment: "Placeholder of the field to write to a task's agent. The argument is the task name."),
                axis: .vertical
            )
            .textFieldStyle(.plain)
            .lineLimit(1...8)
            .focused($isFocused)
            .disabled(conversation.isRunning == false)
            .onSubmit(send)
            HStack(spacing: 8) {
                Text(footer)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                if conversation.canInterrupt {
                    Button {
                        Task { await conversation.interrupt() }
                    } label: {
                        Label {
                            Text("Interrupt", comment: "Button that stops the agent's current turn.")
                        } icon: {
                            Image(systemName: "stop.fill")
                        }
                    }
                    .labelStyle(.iconOnly)
                    .buttonBorderShape(.circle)
                    .help(Text("Interrupt the turn", comment: "Help tag of the composer's Interrupt button."))
                }
                Button(action: send) {
                    Label {
                        Text("Send", comment: "Button that sends the message to the agent.")
                    } icon: {
                        Image(systemName: "arrow.up")
                    }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.circle)
                .keyboardShortcut(AppShortcuts.sendMessage)
                .disabled(conversation.canSend == false)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.background, in: .rect(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(isFocused ? Color.accentColor : Color(nsColor: .separatorColor), lineWidth: 1)
        }
        .onChange(of: conversation.isRunning, initial: true) { _, isRunning in
            if isRunning {
                isFocused = true
            }
        }
    }

    private var footer: String {
        if let model = conversation.model {
            String(localized: "Claude Code · \(model)", comment: "Under the message field: the agent and its model.")
        } else {
            String(localized: "Claude Code", comment: "Under the message field: the agent, before it reports its model.")
        }
    }

    private func send() {
        guard conversation.canSend else { return }
        Task { await conversation.send() }
    }
}
