import AtelierCore
import SwiftUI

/// The menu bar item: the shape of the most urgent state and how many tasks wait. The menu
/// bar draws it in one color, so the shape and the number carry it.
struct AttentionMenuLabel: View {
    let library: TaskLibrary
    let navigator: TaskNavigator

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let summary = AttentionSummary(tasks: library.visibleTasks)
        let symbol = summary.mostUrgentState.map { AgentState($0).symbolName } ?? "tray"
        Group {
            if summary.waitingCount > 0 {
                Label {
                    Text(summary.waitingCount, format: .number)
                } icon: {
                    Image(systemName: symbol)
                }
                .labelStyle(.titleAndIcon)
            } else {
                Image(systemName: symbol)
            }
        }
        .accessibilityLabel(Text(summary.waitingCount > 0
            ? AttentionCopy.waitingCount(summary.waitingCount)
            : String(localized: "Nothing Waiting", comment: "Empty attention panel title.")))
        .onAppear {
            navigator.openWindow = openWindow
        }
    }
}
