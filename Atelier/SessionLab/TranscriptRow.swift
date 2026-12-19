import AtelierCore
import SwiftUI

struct TranscriptRow: View {
    let entry: TranscriptEntry

    var body: some View {
        switch entry.kind {
        case .user(let text):
            row(symbol: "person", label: "You") {
                Text(text)
            }
        case .assistant(let text):
            row(symbol: "sparkle", label: "Agent") {
                Text(text)
            }
        case .toolUse(let toolUse):
            row(symbol: "wrench.and.screwdriver", label: "Tool call") {
                VStack(alignment: .leading, spacing: 2) {
                    Text(toolUse.name)
                        .font(.headline)
                    Text(toolUse.summary)
                        .font(.body.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(6)
                }
            }
        case .toolResult(let result):
            row(symbol: result.isError ? "exclamationmark.circle" : "arrow.turn.down.right", label: "Tool result") {
                Text(result.text.isEmpty ? String(localized: "No output", comment: "Shown for a tool call that printed nothing.") : result.text)
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(8)
            }
        case .permissionAnswered(let request, let allowed):
            row(symbol: allowed ? "checkmark.shield" : "xmark.shield", label: allowed ? "Allowed" : "Denied") {
                Text(allowed ? "Allowed: \(request.exactAction)" : "Denied: \(request.exactAction)")
                    .font(.callout.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(4)
            }
        case .notice(let text):
            Text(text)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    private func row(symbol: String, label: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(.secondary)
                .frame(width: 18)
                .accessibilityLabel(Text(label))
            content()
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
