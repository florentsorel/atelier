/// What a widget shows. A task owns at most one widget of each kind.
public enum WidgetKind: String, Sendable, Codable, CaseIterable {
    case agent
    case terminal
    case preview
    case diff
}
