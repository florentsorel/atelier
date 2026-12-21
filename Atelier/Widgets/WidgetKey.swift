import AtelierCore

/// One widget of one task. A task owns at most one widget of each kind, so the pair names it.
struct WidgetKey: Hashable {
    let taskID: TaskID
    let kind: WidgetKind
}
