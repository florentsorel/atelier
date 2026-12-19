import AtelierCore
import SwiftUI

/// A state as a shape, a word and a color, in a capsule.
struct AgentStateBadge: View {
    let state: AgentState

    var body: some View {
        StateCapsule(
            title: Text(state.title),
            symbolName: state.symbolName,
            symbolColor: state.color,
            textColor: state.textColor,
            background: state.badgeBackground
        )
    }
}

/// The capsule shared by agent states and the quieter session states.
struct StateCapsule: View {
    let title: Text
    let symbolName: String
    let symbolColor: Color
    let textColor: Color
    let background: Color?

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbolName)
                .imageScale(.small)
                .foregroundStyle(symbolColor)
            title
                .foregroundStyle(textColor)
        }
        .font(.subheadline.weight(.semibold))
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 8)
        .frame(height: 20)
        .background(background ?? .clear, in: .capsule)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack(alignment: .leading) {
        ForEach(AgentState.allCases, id: \.self) { state in
            AgentStateBadge(state: state)
        }
    }
    .padding()
}
