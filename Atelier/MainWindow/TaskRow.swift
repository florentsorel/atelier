import AtelierCore
import SwiftUI

/// A task in the sidebar: its state as a shape, its name, and how long it has waited.
struct TaskRow: View {
    let task: AtelierTask

    @Environment(\.backgroundProminence) private var prominence

    private var state: AgentState { AgentState(task.state) }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: state.symbolName)
                .imageScale(.small)
                .foregroundStyle(prominence == .increased ? AnyShapeStyle(.primary) : AnyShapeStyle(state.color))
                .frame(width: 16)
                .accessibilityHidden(true)
            Text(task.name)
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(task.state == .upcoming ? .secondary : .primary)
            Spacer(minLength: 4)
            if showsElapsedTime {
                TimelineView(.periodic(from: task.stateEnteredAt, by: 60)) { context in
                    Text(ElapsedTime(from: task.stateEnteredAt, to: context.date).text)
                        .font(.callout)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
        }
        .help(Text(state.title))
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(state.title))
    }

    /// Waiting and working tasks say since when: that is what tells which one to look at.
    private var showsElapsedTime: Bool {
        switch task.state {
        case .permission, .waiting, .running: true
        case .upcoming, .review, .done, .failed: false
        }
    }
}
