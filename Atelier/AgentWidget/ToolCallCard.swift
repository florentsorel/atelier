import AtelierCore
import SwiftUI

/// A tool call of the agent, with what it does and, once it has run, what it printed.
struct ToolCallCard: View {
    let toolUse: ToolUse
    let result: ToolResult?

    @State private var isExpanded = false
    private static let collapsedLines = 6

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            if let result, result.text.isEmpty == false {
                Divider()
                output(result.text)
            }
        }
        .clipShape(.rect(cornerRadius: 10))
        .overlay {
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(.separator)
        }
        .accessibilityElement(children: .contain)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: symbolName)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(toolUse.name)
                .fontWeight(.semibold)
            Text(toolUse.summary)
                .font(.callout.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(isExpanded ? nil : 2)
                .truncationMode(.middle)
                .textSelection(.enabled)
            Spacer(minLength: 0)
            status
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.fill.quaternary)
    }

    @ViewBuilder
    private var status: some View {
        if let result {
            if result.isError {
                Label {
                    Text("Failed", comment: "A tool call that returned an error.")
                } icon: {
                    Image(systemName: "xmark")
                }
                .font(.callout.weight(.semibold))
                .foregroundStyle(Color(.stateErrorText))
            }
        } else {
            ProgressView()
                .controlSize(.mini)
                .accessibilityLabel(Text("Running", comment: "VoiceOver label of a tool call that has not returned yet."))
        }
    }

    private func output(_ text: String) -> some View {
        let isLong = text.split(separator: "\n", omittingEmptySubsequences: false).count > Self.collapsedLines
        return VStack(alignment: .leading, spacing: 6) {
            Text(text)
                .font(.callout.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(isExpanded ? nil : Self.collapsedLines)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            if isLong || isExpanded {
                Button(isExpanded
                    ? String(localized: "Show Less", comment: "Collapses a tool call's output.")
                    : String(localized: "Show All", comment: "Expands a tool call's output.")) {
                    isExpanded.toggle()
                }
                .buttonStyle(.link)
                .font(.callout)
            }
        }
        .padding(12)
    }

    private var symbolName: String {
        switch toolUse.name {
        case "Bash": "terminal"
        case "Read": "doc.text"
        case "Write", "Edit", "MultiEdit", "NotebookEdit": "pencil"
        case "Grep", "Glob": "magnifyingglass"
        case "WebFetch", "WebSearch": "globe"
        case "Task", "Agent": "person.2"
        default: "wrench.and.screwdriver"
        }
    }
}
