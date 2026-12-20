import AtelierCore
import Foundation

extension WidgetKind {
    var title: String {
        switch self {
        case .agent: String(localized: "Agent", comment: "Widget kind: the agent conversation.")
        case .terminal: String(localized: "Terminal", comment: "Widget kind: a terminal.")
        case .preview: String(localized: "Preview", comment: "Widget kind: a web preview.")
        case .diff: String(localized: "Diff", comment: "Widget kind: the changes of the task.")
        }
    }

    var symbolName: String {
        switch self {
        case .agent: "text.bubble"
        case .terminal: "terminal"
        case .preview: "globe"
        case .diff: "plusminus"
        }
    }
}
