import AtelierCore
import SwiftUI

/// Stands in for a widget's content until the real widgets exist.
struct PlaceholderPane: View {
    let kind: WidgetKind

    var body: some View {
        ContentUnavailableView {
            Label(kind.title, systemImage: kind.symbolName)
        } description: {
            Text("Placeholder widget", comment: "Description of a widget that has no content yet.")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    PlaceholderPane(kind: .terminal)
        .frame(width: 320, height: 220)
}
