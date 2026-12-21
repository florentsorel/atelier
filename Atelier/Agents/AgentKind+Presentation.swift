import AtelierCore
import Foundation

extension AgentKind {
    /// The product's own name, the same in every language.
    var name: String {
        switch self {
        case .claudeCode: "Claude Code"
        case .geminiCLI: "Gemini CLI"
        }
    }
}
