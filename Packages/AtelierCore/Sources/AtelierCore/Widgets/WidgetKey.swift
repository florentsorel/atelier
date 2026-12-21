/// One widget of one task. A task owns at most one widget of each kind, so the pair names it.
public struct WidgetKey: Hashable, Sendable {
    public let taskID: TaskID
    public let kind: WidgetKind

    public init(taskID: TaskID, kind: WidgetKind) {
        self.taskID = taskID
        self.kind = kind
    }
}
