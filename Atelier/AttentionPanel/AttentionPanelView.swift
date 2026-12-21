import AtelierCore
import SwiftUI

/// The tasks waiting for the user, permissions first, with what each one asks.
struct AttentionPanelView: View {
    let library: TaskLibrary
    let navigator: TaskNavigator
    let shortcuts: GlobalShortcuts

    var body: some View {
        let summary = AttentionSummary(tasks: library.visibleTasks)
        VStack(spacing: 0) {
            if summary.waitingCount > 0 {
                Text(AttentionCopy.waitingCount(summary.waitingCount))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(rows(of: summary.queue)) { row in
                            AttentionRowView(row: row, library: library, navigator: navigator)
                            Divider()
                                .padding(.horizontal, 12)
                        }
                    }
                }
            } else {
                ContentUnavailableView {
                    Label(String(localized: "Nothing Waiting", comment: "Empty attention panel title."), systemImage: "tray")
                } description: {
                    Text("Tasks that need you show up here.", comment: "Empty attention panel description.")
                }
                .frame(maxHeight: .infinity)
            }
            AttentionPanelFooter(summary: summary, shortcuts: shortcuts)
        }
        .frame(minWidth: 280, minHeight: 200)
    }

    private func rows(of queue: AttentionQueue) -> [AttentionRow] {
        queue.rows(
            permission: library.oldestAnswerablePermission,
            question: { library.conversation(for: $0).transcript.lastAgentText }
        )
    }
}

/// The tasks that work without the user, and the shortcut that reaches the next waiting one.
private struct AttentionPanelFooter: View {
    let summary: AttentionSummary
    let shortcuts: GlobalShortcuts

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let working = AttentionCopy.working(summary.working) {
                Text(working)
            }
            ForEach(shortcuts.unavailable, id: \.problem) { group in
                Label {
                    Text(AttentionCopy.unavailable(group.shortcuts, group.problem))
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
            }
            let next = AppShortcuts.nextWaitingTask
            if shortcuts.problem(for: next.action) == nil {
                HStack(spacing: 6) {
                    KeyCap(label: next.symbols)
                    Text("next waiting task", comment: "Key hint at the bottom of the attention panel, after the ⌃⇥ key.")
                }
                .accessibilityElement(children: .combine)
            }
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.background.secondary)
        .overlay(alignment: .top) { Divider() }
    }
}
