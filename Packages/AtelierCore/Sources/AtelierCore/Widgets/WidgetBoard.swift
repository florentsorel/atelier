/// The placement of each widget of one task, and the frame of its window when it was last
/// detached. It is saved, so that the app knows on the next launch which widgets need a window
/// of their own, and where.
public struct WidgetBoard: Sendable, Equatable {
    /// The widgets in the order the task shows them.
    public private(set) var widgets: [WidgetKind]
    private var detached: Set<WidgetKind>
    /// Kept while the widget is docked, so that detaching it again puts its window back where
    /// the user left it.
    private var frames: [WidgetKind: WidgetFrame]

    /// Every widget starts docked, with no frame.
    public init(widgets: [WidgetKind]) {
        var seen = Set<WidgetKind>()
        self.widgets = widgets.filter { seen.insert($0).inserted }
        self.detached = []
        self.frames = [:]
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

    /// Gives the task a widget, docked. Returns whether it is new.
    @discardableResult
    public mutating func add(_ widget: WidgetKind) -> Bool {
        guard widgets.contains(widget) == false else { return false }
        widgets.append(widget)
        return true
    }

    /// Takes the widget away from the task, and closes its window if it had one. Its frame is
    /// kept, so that the widget comes back where the user left it. Returns whether the task had it.
    @discardableResult
    public mutating func remove(_ widget: WidgetKind) -> Bool {
        guard let index = widgets.firstIndex(of: widget) else { return false }
        widgets.remove(at: index)
        detached.remove(widget)
        return true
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

    /// Docks every widget and returns the ones that moved.
    @discardableResult
    public mutating func attachAll() -> [WidgetKind] {
        let moved = detachedWidgets
        detached.removeAll()
        return moved
    }

    /// Closing a widget's window docks the widget again: the task keeps it, and the user
    /// gets it back in the main window instead of losing it.
    @discardableResult
    public mutating func windowClosed(_ widget: WidgetKind) -> Bool {
        attach(widget)
    }

    public func frame(of widget: WidgetKind) -> WidgetFrame? {
        frames[widget]
    }

    /// Remembers where the widget's window is. Returns whether anything changed, so that the
    /// caller saves only a real move. A frame with no area is ignored.
    @discardableResult
    public mutating func setFrame(_ frame: WidgetFrame, of widget: WidgetKind) -> Bool {
        guard widgets.contains(widget), frame.isUsable, frames[widget] != frame else { return false }
        frames[widget] = frame
        return true
    }
}

extension WidgetBoard: Codable {
    private enum CodingKeys: String, CodingKey {
        case widgets
        case detached
        case frames
    }

    /// Boards saved before frames existed have no `frames` key.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        widgets = try container.decode([WidgetKind].self, forKey: .widgets)
        detached = try container.decode(Set<WidgetKind>.self, forKey: .detached)
        frames = try container.decodeIfPresent([WidgetKind: WidgetFrame].self, forKey: .frames) ?? [:]
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(widgets, forKey: .widgets)
        try container.encode(detachedWidgets, forKey: .detached)
        try container.encode(frames, forKey: .frames)
    }
}
