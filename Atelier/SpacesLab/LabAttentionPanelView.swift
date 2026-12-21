import AtelierCore
import SwiftUI

/// Sample rows for the attention panel: each detached widget stands for a task that waits.
struct LabAttentionPanelView: View {
    let lab: SpacesLab

    var body: some View {
        List(lab.board.detachedWidgets, id: \.self) { kind in
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Label(kind.title, systemImage: kind.symbolName)
                        .font(.headline)
                    AgentStateBadge(state: kind.sampleState)
                }
                Spacer()
                Button(String(localized: "Go", comment: "Button in the attention panel that activates a widget window.")) {
                    lab.show(kind)
                }
                .accessibilityLabel(String(
                    localized: "Go to \(kind.title)",
                    comment: "Accessibility label of the button that activates a widget window."
                ))
            }
            .padding(.vertical, 2)
        }
        .overlay {
            if lab.board.detachedWidgets.isEmpty {
                ContentUnavailableView(
                    String(localized: "Nothing Waiting", comment: "Empty attention panel title."),
                    systemImage: "tray",
                    description: Text("Detach a widget in the Spaces Lab to see it here.", comment: "Empty attention panel description.")
                )
            }
        }
    }
}

private extension WidgetKind {
    /// A fixed state per widget, so that the sample rows show the design system's badges.
    var sampleState: AgentState {
        switch self {
        case .agent: .permission
        case .terminal: .waiting
        case .preview, .diff: .review
        }
    }
}
