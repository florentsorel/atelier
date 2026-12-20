import AtelierCore
import SwiftUI

/// A detached widget in the lab window: where its window is, and what can be done with it.
struct DetachedWidgetRow: View {
    let kind: WidgetKind
    let presence: SpacePresence
    @Binding var isOnAllSpaces: Bool
    let show: () -> Void
    let bringHere: () -> Void
    let attach: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Label(kind.title, systemImage: kind.symbolName)
                    .font(.headline)
                Label(presence.title, systemImage: presence.symbolName)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Button(String(localized: "Show", comment: "Button that activates a widget window, switching Space if needed.")) {
                show()
            }
            .accessibilityLabel(String(localized: "Show \(kind.title)", comment: "Accessibility label of the Show button."))
            Button(String(localized: "Bring Here", comment: "Button that moves a widget window to the current Space.")) {
                bringHere()
            }
            .accessibilityLabel(String(localized: "Bring \(kind.title) to This Space", comment: "Accessibility label of the Bring Here button."))
            .disabled(isOnAllSpaces)
            Toggle(String(localized: "All Spaces", comment: "Toggle that shows a widget window on every Space."), isOn: $isOnAllSpaces)
                .toggleStyle(.button)
                .accessibilityLabel(String(localized: "Show \(kind.title) on All Spaces", comment: "Accessibility label of the All Spaces toggle."))
            Button(String(localized: "Attach", comment: "Button that puts a detached widget back in its task window.")) {
                attach()
            }
            .accessibilityLabel(String(localized: "Attach \(kind.title)", comment: "Accessibility label of the Attach button."))
        }
    }
}
