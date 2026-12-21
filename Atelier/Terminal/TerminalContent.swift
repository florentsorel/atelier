import AtelierCore
import SwiftUI

/// A task's terminal as it shows in its pane or its own window: the screen on the design
/// system's sunken background, and what to do once the shell has ended.
struct TerminalContent: View {
    let session: TerminalSession

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                TerminalHost(session: session)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                if case .failed(let error) = session.status {
                    ContentUnavailableView {
                        Label(String(localized: "The Terminal Could Not Start", comment: "Title shown in a terminal whose shell could not start."), systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(error.message)
                    } actions: {
                        Button(String(localized: "Try Again", comment: "Button that starts a terminal's shell again after it could not start.")) {
                            session.startAgain()
                        }
                    }
                    .background(Color(.terminalBackground))
                }
            }
            if case .ended(let ending) = session.status {
                Divider()
                HStack(spacing: 8) {
                    Text(ending.message)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(String(localized: "Start New Shell", comment: "Button that starts a new shell in a terminal whose shell ended.")) {
                        session.startAgain()
                        session.focus()
                    }
                }
                .font(.callout)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
        }
        .background(Color(.terminalBackground))
    }
}
