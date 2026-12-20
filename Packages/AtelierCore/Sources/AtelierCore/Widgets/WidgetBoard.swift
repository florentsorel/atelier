/// The placement of each widget of one task. It is saved, so that the app knows on the next
/// launch which widgets need a window of their own.
public struct WidgetBoard: Sendable, Codable, Equatable {
    /// The widgets in the order the task shows them.
    public private(set) var widgets: [WidgetKind]
    private var detached: Set<WidgetKind>

    /// Every widget starts docked.
    public init(widgets: [WidgetKind]) {
        var seen = Set<WidgetKind>()
        self.widgets = widgets.filter { seen.insert($0).inserted }
        self.detached = []
    }

    public func placement(of widget: WidgetKind) -> WidgetPlacement? {
        guard widgets.contains(widget) else { return nil }
        return detached.contains(widget) ? .detached : .docked
    }

    public var dockedWidgets: [WidgetKind] {
        widgets.filter { detached.contains($0) == false }
    }

    public var detachedWidgets: [WidgetKind] {
        widgets.filter { detached.contains($0) }
    }

    /// Returns whether the widget moved, so that the caller opens a window only once.
    @discardableResult
    public mutating func detach(_ widget: WidgetKind) -> Bool {
        guard widgets.contains(widget) else { return false }
        return detached.insert(widget).inserted
    }

    /// Returns whether the widget moved, so that the caller closes a window only once.
    @discardableResult
    public mutating func attach(_ widget: WidgetKind) -> Bool {
        detached.remove(widget) != nil
    }

    /// Closing a widget's window docks the widget again: the task keeps it, and the user
    /// gets it back in the main window instead of losing it.
    @discardableResult
    public mutating func windowClosed(_ widget: WidgetKind) -> Bool {
        attach(widget)
    }
}
