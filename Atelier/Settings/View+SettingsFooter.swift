import SwiftUI

extension View {
    /// Explanations under or beside settings, in the secondary callout style.
    func settingsFooter() -> some View {
        font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
