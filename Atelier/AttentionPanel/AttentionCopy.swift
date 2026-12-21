import AtelierCore
import Foundation

/// The sentences the attention panel and the menu bar item share.
enum AttentionCopy {
    static func waitingCount(_ count: Int) -> String {
        String(localized: "\(count) tasks need you", comment: "Attention panel and menu bar heading. The argument is how many tasks wait for the user.")
    }

    /// `nil` when no agent works on its own.
    static func working(_ tasks: [AtelierTask]) -> String? {
        let names = tasks.map(\.name)
        switch names.count {
        case 0:
            return nil
        case 1:
            return String(localized: "\(names[0]) is working without you.", comment: "Attention panel footer. The argument is the name of the one task whose agent is running.")
        default:
            let list = names.formatted(.list(type: .and))
            return String(localized: "\(list) are working without you.", comment: "Attention panel footer. The argument lists the names of the tasks whose agent is running, such as “amm and infra”.")
        }
    }

    /// How long the row's task has waited, said for what it waits on.
    static func waited(_ reason: AttentionRow.Reason, for elapsed: String) -> String {
        switch reason {
        case .permission, .question:
            String(localized: "Waiting for \(elapsed)", comment: "Attention row: how long the task has waited for the user. The argument is a duration such as “6 min”.")
        case .review:
            String(localized: "Ready for \(elapsed)", comment: "Attention row: how long the task's work has waited for review. The argument is a duration such as “20 min”.")
        case .failure:
            String(localized: "Stopped \(elapsed) ago", comment: "Attention row: how long ago the task's agent stopped without finishing. The argument is a duration such as “5 min”.")
        }
    }

    static func unavailable(_ shortcuts: [GlobalShortcut], _ problem: GlobalHotKeyError) -> String {
        let symbols = shortcuts.map(\.symbols).joined(separator: " ")
        return String(localized: "Shortcuts not available: \(symbols). \(problem.appShortcutMessage)", comment: "Shown when global shortcuts could not be registered. The first argument lists them, such as “⌃⇥ ⌃⌥N”, the second gives the reason.")
    }
}
