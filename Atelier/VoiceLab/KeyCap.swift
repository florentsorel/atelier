import SwiftUI

/// A key of the keyboard, drawn like the ones in macOS menus and help.
struct KeyCap: View {
    let label: String

    var body: some View {
        Text(label)
            .font(.caption.monospaced())
            .padding(.horizontal, 6)
            .frame(minWidth: 22, minHeight: 20)
            .background(.background, in: .rect(cornerRadius: 5))
            .overlay {
                RoundedRectangle(cornerRadius: 5)
                    .strokeBorder(.separator)
            }
    }
}

#Preview {
    HStack {
        KeyCap(label: "⌥")
        KeyCap(label: "Space")
        KeyCap(label: "esc")
    }
    .padding()
}
