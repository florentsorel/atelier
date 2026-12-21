import AtelierCore
import SwiftUI

/// A task of the attention queue: its state as a shape, a word and a color, its name, what it
/// asks and since when. A click on the row goes to the task. A permission is answered here
/// with its exact command in view, and no shortcut answers it.
struct AttentionRowView: View {
    let row: AttentionRow
    let library: TaskLibrary
    let navigator: TaskNavigator

    private var state: AgentState { AgentState(row.task.state) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                navigator.show(row.id)
            } label: {
                summary
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .help(Text("Go to the task", comment: "Help tag of a row of the attention panel."))
            .accessibilityHint(Text("Brings the task's agent forward, in the main window or in its own window.", comment: "Accessibility hint of a row of the attention panel."))

            if case .permission(let request?) = row.reason {
                AttentionPermissionView(
                    request: request,
                    taskName: row.task.name,
                    pendingCount: library.answerablePermissions(row.id).count,
                    isAnswerable: library.conversation(for: row.id).canAnswer(request)
                ) { allow in
                    let conversation = library.conversation(for: row.id)
                    Task { await conversation.answer(request, allow: allow) }
                }
                .id(request.id)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(row.task.name)
                    .font(.headline)
                    .lineLimit(1)
                Text(row.task.projectFolder.lastPathComponent)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                AgentStateBadge(state: state)
            }
            .truncationMode(.tail)
            if let detail {
                detail
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            TimelineView(.periodic(from: row.waitingSince, by: 60)) { context in
                Text(AttentionCopy.waited(row.reason, for: ElapsedTime(from: row.waitingSince, to: context.date).text))
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var detail: Text? {
        switch row.reason {
        case .permission(let request):
            request == nil
                ? Text("Open the task to see the request.", comment: "Attention row of a permission whose request this panel cannot answer.")
                : nil
        case .question(let question?):
            Text(Self.inlineMarkdown(question))
        case .question(nil), .review:
            nil
        case .failure:
            Text("The agent stopped without finishing.", comment: "Attention row of a task whose agent stopped on an error.")
        }
    }

    /// Agents write Markdown. Inline marks such as code spans are drawn; anything else stays text.
    private static func inlineMarkdown(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}

/// The exact command the agent wants to run, with Deny and Allow. The buttons wait a moment
/// after the command comes into view, and again whenever the row moves under the pointer: the
/// next request, or another task's row, can take the place of the one just answered.
private struct AttentionPermissionView: View {
    let request: PermissionRequest
    let taskName: String
    /// The requests of the task that can be answered, this one included.
    let pendingCount: Int
    let isAnswerable: Bool
    let answer: (_ allow: Bool) -> Void

    @State private var reveal = PermissionReveal(shownAt: .now)
    @State private var now = Date.now

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(request.toolName)
                Spacer()
                if pendingCount > 1 {
                    Text("Request 1 of \(pendingCount)", comment: "Attention panel: the request shown is the oldest of several that the same task waits on. The argument is how many.")
                        .monospacedDigit()
                }
            }
            .font(.callout)
            .foregroundStyle(.secondary)
            Text(request.exactAction)
                .font(.body.monospaced())
                .textSelection(.enabled)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.background, in: .rect(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Color(.stateWait), lineWidth: 1)
                }
            HStack {
                Spacer()
                Button(String(localized: "Deny", comment: "Button that refuses the tool the agent asked for.")) { answer(false) }
                    .accessibilityLabel(Text("Deny \(request.menuSummary)", comment: "Accessibility label of the Deny button of the attention panel. The argument is the start of the command."))
                    .accessibilityHint(Text("Refuses the request of \(taskName).", comment: "Accessibility hint of the Deny button of the attention panel. The argument is the task name."))
                Button(String(localized: "Allow", comment: "Button that lets the agent use the tool it asked for.")) { answer(true) }
                    .accessibilityLabel(Text("Allow \(request.menuSummary)", comment: "Accessibility label of the Allow button of the attention panel. The argument is the start of the command."))
                    .accessibilityHint(Text("Lets the agent of \(taskName) go ahead.", comment: "Accessibility hint of the Allow button of the attention panel. The argument is the task name."))
            }
            .disabled(isAnswerable == false || reveal.isAnswerable(at: now) == false)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .global).minY
        } action: { _ in
            reveal = PermissionReveal(shownAt: .now)
        }
        .task(id: reveal) {
            guard (try? await Task.sleep(for: reveal.remaining(at: .now))) != nil else { return }
            now = .now
        }
    }
}
