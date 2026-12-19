import AtelierCore
import SwiftUI

/// The window title, the folder below it, and the session's state beside them, as in
/// the main window's toolbar.
struct SessionLabTitle: View {
    let folder: URL?
    let status: SessionStatus?

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Session Lab")
                    .font(.headline)
                if let folder {
                    Text(folder.lastPathComponent)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .fixedSize()
            if let status {
                SessionStatusLabel(status: status)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
