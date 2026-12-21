/// What a widget shows. A task owns at most one widget of each kind.
///
/// Its raw value is stored in task boards and in frame dictionaries: renaming a case makes
/// the boards already saved unreadable.
public enum WidgetKind: String, Sendable, Codable, CodingKeyRepresentable, CaseIterable {
    case agent
    case terminal
    case preview
    case diff
}
