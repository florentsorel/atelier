import AtelierCore
import SwiftUI

/// What the voice panel shows at each step: listening, then what was understood, then the
/// confirmation that only the screen can give.
struct VoicePanelView: View {
    static let width: CGFloat = 440

    let lab: VoiceLab

    var body: some View {
        content
            .padding(16)
            .frame(width: Self.width, alignment: .leading)
            .background(.regularMaterial, in: .rect(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(.separator)
            }
            .onChange(of: lab.session.phase) { _, phase in
                if let announcement = phase.announcement {
                    AccessibilityNotification.Announcement(announcement).post()
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch lab.session.phase {
        case .idle:
            EmptyView()
        case .listening(let partial):
            listening(partial: partial, isFinishing: false)
        case .recognizing(let partial):
            listening(partial: partial, isFinishing: true)
        case .understood(let command, _):
            understood(command)
        case .notUnderstood(let reason, let transcript):
            outcome(
                symbolName: "questionmark",
                title: Text("No Task Understood", comment: "Voice panel title when the transcript leads to no task."),
                message: reason.message,
                quote: transcript
            )
        case .confirmed(let command):
            outcome(
                symbolName: "checkmark",
                title: Text("Confirmed for \(command.taskName)", comment: "Voice panel title after the user confirms. The argument is a task name."),
                message: String(localized: "The Voice Lab sends nothing to an agent.", comment: "Voice panel: reminder that the lab does not send the command."),
                quote: command.instruction,
                showsDismiss: false
            )
        case .failed(let failure):
            outcome(
                symbolName: "exclamationmark",
                title: Text("Not Heard", comment: "Voice panel title when listening failed."),
                message: failure.message,
                quote: nil,
                opensMicrophoneSettings: failure == .microphoneDenied
            )
        }
    }

    // MARK: Steps

    private func listening(partial: String, isFinishing: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                symbol("mic.fill")
                MicrophoneLevelMeter(levels: lab.levels)
                Spacer()
                if isFinishing {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityLabel(Text("Recognizing", comment: "Accessibility label of the voice panel while it finishes recognition."))
                } else if let since = lab.listeningSince {
                    Text(timerInterval: since...Date.distantFuture, countsDown: false)
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            Group {
                if partial.isEmpty {
                    Text("Listening…", comment: "Voice panel placeholder before any word is recognized.")
                        .foregroundStyle(.secondary)
                } else {
                    Text(partial)
                }
            }
            .font(.title3.weight(.semibold))
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                if let shortcut = lab.shortcut {
                    KeyCap(label: shortcut.modifiers.symbols)
                    KeyCap(label: shortcut.keySymbol(spaceName: KeyCombination.spaceName))
                }
                if isFinishing {
                    Text("Recognizing the last words…", comment: "Voice panel hint after the shortcut is released.")
                } else {
                    Text("Release to finish", comment: "Voice panel hint while the shortcut is held.")
                    Spacer()
                    Button(role: .cancel) {
                        lab.cancel()
                    } label: {
                        Text("Cancel", comment: "Voice panel button that stops listening or drops the understood command.")
                    }
                    .controlSize(.small)
                }
            }
            .font(.callout)
            .foregroundStyle(.secondary)
        }
    }

    private func understood(_ command: VoiceCommand) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(command.taskName, systemImage: "square.stack")
                .font(.callout.weight(.semibold))
                .padding(.horizontal, 8)
                .frame(height: 24)
                .background(.quaternary, in: .rect(cornerRadius: 6))
                .accessibilityLabel(Text("Task: \(command.taskName)", comment: "Accessibility label of the task understood by voice."))
            Text("“\(command.instruction)”", comment: "Voice panel: the instruction understood, in quotation marks.")
                .font(.title3.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            HStack(spacing: 8) {
                Button {
                    lab.confirm()
                } label: {
                    Text("Confirm", comment: "Voice panel button that confirms the understood command.")
                }
                .keyboardShortcut(.defaultAction)
                Button(role: .cancel) {
                    lab.cancel()
                } label: {
                    Text("Cancel", comment: "Voice panel button that stops listening or drops the understood command.")
                }
                .keyboardShortcut(.cancelAction)
                Spacer()
                Text("Voice never confirms on its own.", comment: "Voice panel reminder that only the screen confirms a command.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func outcome(
        symbolName: String,
        title: Text,
        message: String,
        quote: String?,
        showsDismiss: Bool = true,
        opensMicrophoneSettings: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                symbol(symbolName)
                title
                    .font(.headline)
            }
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
            if let quote, quote.isEmpty == false {
                Text("“\(quote)”", comment: "Voice panel: what was heard, in quotation marks.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            if showsDismiss {
                HStack(spacing: 8) {
                    if opensMicrophoneSettings {
                        Button {
                            lab.openMicrophoneSettings()
                            lab.cancel()
                        } label: {
                            Text("Open Privacy Settings", comment: "Button that opens the microphone pane of System Settings.")
                        }
                        .keyboardShortcut(.defaultAction)
                    }
                    Button(role: .cancel) {
                        lab.cancel()
                    } label: {
                        Text("Dismiss", comment: "Voice panel button that closes the panel.")
                    }
                    .keyboardShortcut(.cancelAction)
                }
            }
        }
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.body.weight(.semibold))
            .foregroundStyle(.background)
            .frame(width: 32, height: 32)
            .background(.primary, in: .circle)
            .accessibilityHidden(true)
    }
}

private extension PushToTalkPhase {
    /// What VoiceOver says when the panel changes step. Partial text is not read while the user
    /// speaks, so that the announcement does not talk over them.
    var announcement: String? {
        switch self {
        case .listening(let partial) where partial.isEmpty:
            String(localized: "Listening", comment: "VoiceOver announcement when the voice panel starts listening.")
        case .understood(let command, _):
            String(localized: "\(command.taskName): \(command.instruction). Confirm or cancel.", comment: "VoiceOver announcement of an understood command.")
        case .notUnderstood(let reason, _):
            reason.message
        case .failed(let failure):
            failure.message
        default:
            nil
        }
    }
}
