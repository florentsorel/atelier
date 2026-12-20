import AtelierCore
import SwiftUI

/// A docked placeholder widget in the lab window, with the button that detaches it.
struct DockedWidgetTile: View {
    let kind: WidgetKind
    let detach: () -> Void

    var body: some View {
        GroupBox {
            VStack(spacing: 8) {
                Label(kind.title, systemImage: kind.symbolName)
                    .font(.headline)
                Button(String(localized: "Detach", comment: "Button that moves a widget into its own window.")) {
                    detach()
                }
                .accessibilityLabel(String(
                    localized: "Detach \(kind.title)",
                    comment: "Accessibility label of the button that detaches a widget."
                ))
            }
            .frame(maxWidth: .infinity, minHeight: 64)
        }
    }
}
