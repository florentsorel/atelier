import AtelierCore
import SwiftUI

struct TranscriptRow: View {
    let entry: TranscriptEntry

    var body: some View {
        switch entry.kind {
        case .user(let text):
            Text(text)
                .textSelection(.enabled)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.fill.tertiary, in: .rect(cornerRadius: 12))
                .frame(maxWidth: 420, alignment: .trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text("You: \(text)", comment: "VoiceOver label of a message the user sent to the agent."))
        case .assistant(let text):
            Text(Self.markdown(text))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .tool(let toolUse, let result):
            ToolCallCard(toolUse: toolUse, result: result)
        case .permissionAnswered(let request, let allowed):
            Label {
                Text(allowed
                    ? String(localized: "Allowed: \(request.exactAction)", comment: "Transcript line after the user allows a tool call. The argument is the exact command.")
                    : String(localized: "Denied: \(request.exactAction)", comment: "Transcript line after the user denies a tool call. The argument is the exact command."))
                    .font(.callout.monospaced())
                    .lineLimit(4)
                    .textSelection(.enabled)
            } icon: {
                Image(systemName: allowed ? "checkmark.shield" : "xmark.shield")
            }
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        case .notice(let text):
            Text(text)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    /// The agent writes Markdown. Inline styles (bold, code, links) are shown; line breaks
    /// are kept as written.
    private static func markdown(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}

#Preview {
    VStack(spacing: 14) {
        TranscriptRow(entry: TranscriptEntry(kind: .user("Rename the file and run the tests.")))
        TranscriptRow(entry: TranscriptEntry(kind: .assistant("Renamed `a.txt`. The **42** tests pass.")))
        TranscriptRow(entry: TranscriptEntry(kind: .tool(
            ToolUse(id: "t", name: "Bash", input: .object(["command": "swift test"])),
            result: ToolResult(toolUseID: "t", text: "Test run with 42 tests passed.", isError: false)
        )))
        TranscriptRow(entry: TranscriptEntry(kind: .notice("You stopped the turn.")))
    }
    .padding()
    .frame(width: 560)
}
