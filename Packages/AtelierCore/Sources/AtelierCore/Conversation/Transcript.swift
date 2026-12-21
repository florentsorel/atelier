import Foundation

/// A conversation with an agent as the user reads it: messages, tool calls with their
/// results, decisions and notices, in order.
public struct Transcript: Sendable, Equatable {
    public private(set) var entries: [TranscriptEntry] = []

    public init() {}

    public var isEmpty: Bool { entries.isEmpty }

    /// What the agent last said, unless the user has written since: when the turn ends on a
    /// question, this is the question.
    public var lastAgentText: String? {
        for entry in entries.reversed() {
            switch entry.kind {
            case .assistant(let text): return text
            case .user: return nil
            case .tool, .permissionAnswered, .notice: continue
            }
        }
        return nil
    }

    public mutating func appendUser(_ text: String) {
        entries.append(TranscriptEntry(kind: .user(text)))
    }

    public mutating func appendNotice(_ text: String) {
        entries.append(TranscriptEntry(kind: .notice(text)))
    }

    public mutating func appendDecision(on request: PermissionRequest, allowed: Bool) {
        entries.append(TranscriptEntry(kind: .permissionAnswered(request, allowed: allowed)))
    }

    /// Adds what the agent said or did. Other messages change nothing here.
    public mutating func append(_ message: StreamMessage) {
        switch message {
        case .assistant(let blocks):
            for block in blocks {
                switch block {
                case .text(let text): entries.append(TranscriptEntry(kind: .assistant(text)))
                case .toolUse(let toolUse): entries.append(TranscriptEntry(kind: .tool(toolUse, result: nil)))
                }
            }
        case .toolResults(let results):
            for result in results {
                attach(result)
            }
        default:
            break
        }
    }

    private mutating func attach(_ result: ToolResult) {
        let index = entries.lastIndex { entry in
            if case .tool(let toolUse, nil) = entry.kind { toolUse.id == result.toolUseID } else { false }
        }
        guard let index, case .tool(let toolUse, _) = entries[index].kind else { return }
        entries[index].kind = .tool(toolUse, result: result)
    }
}
