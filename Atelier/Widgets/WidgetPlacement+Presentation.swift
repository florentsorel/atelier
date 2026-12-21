import AtelierCore

extension WidgetPlacement {
    /// The symbol of the action that moves a widget to this placement.
    var actionSymbolName: String {
        switch self {
        case .docked: "arrow.down.backward.square"
        case .detached: "arrow.up.forward.square"
        }
    }
}
