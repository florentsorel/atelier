import AtelierCore
import Foundation

extension PermissionRequest {
    /// What the agent wants to run, exactly: the shell command, or the whole input.
    var exactAction: String {
        command ?? input.prettyPrinted
    }

    /// The start of the exact action on one line, short enough for a menu item.
    var menuSummary: String {
        let line = exactAction
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.isEmpty == false }
            .joined(separator: " ")
        guard line.count > Self.menuSummaryLength else { return line }
        return line.prefix(Self.menuSummaryLength - 1) + "…"
    }

    private static let menuSummaryLength = 48
}

