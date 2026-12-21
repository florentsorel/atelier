import AtelierCore
import SwiftUI

/// A button that shows a shortcut's keys and records new ones when pressed.
struct ShortcutRecorder: View {
    /// The name of what the keys do, for VoiceOver.
    let title: String
    /// The keys as menus write them, or `nil` when there is no shortcut.
    let keys: String?
    /// The keys still to press after the modifiers, while recording, such as "1…9".
    var pendingKey = "…"
    var onStart: () -> Void = {}
    let onKeys: (KeyCombination) -> Void
    /// `nil` when the shortcut cannot be removed.
    let onRemove: (() -> Void)?

    @State private var recorder = KeyRecorder()

    var body: some View {
        HStack(spacing: 4) {
            Group {
                if recorder.isRecording {
                    Button(action: recorder.stop) {
                        label(recordingText)
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button(action: startRecording) {
                        label(keys ?? String(localized: "None", comment: "Shortcut recorder: the action has no shortcut."))
                            .foregroundStyle(keys == nil ? .secondary : .primary)
                    }
                    .buttonStyle(.bordered)
                }
            }
            .accessibilityLabel(Text("\(title) shortcut", comment: "VoiceOver label of a shortcut recorder. The argument is the action's name."))
            .accessibilityValue(recorder.isRecording
                ? String(localized: "Recording", comment: "VoiceOver value of a shortcut recorder that waits for keys.")
                : keys ?? String(localized: "None", comment: "Shortcut recorder: the action has no shortcut."))
            .accessibilityHint(Text("Press to type new keys. Escape cancels, Delete removes the shortcut.", comment: "VoiceOver hint of a shortcut recorder."))
            .help(recorder.isRecording
                ? String(localized: "Type the new keys. Escape cancels, Delete removes the shortcut.", comment: "Tooltip of a shortcut recorder while it records.")
                : String(localized: "Click to change the keys.", comment: "Tooltip of a shortcut recorder."))

            Button {
                recorder.stop()
                onRemove?()
            } label: {
                Label {
                    Text("Remove Shortcut", comment: "Button that removes the keys of a shortcut.")
                } icon: {
                    Image(systemName: "xmark.circle.fill")
                }
                .labelStyle(.iconOnly)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
            .help(String(localized: "Remove Shortcut", comment: "Button that removes the keys of a shortcut."))
            .opacity(keys != nil && onRemove != nil ? 1 : 0)
            .disabled(keys == nil || onRemove == nil)
        }
        .onDisappear(perform: recorder.stop)
    }

    private var recordingText: String {
        let held = recorder.heldModifiers
        return held.isEmpty
            ? String(localized: "Type Keys", comment: "Shortcut recorder while it waits for keys.")
            : held.symbols + pendingKey
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.body.monospaced())
            .lineLimit(1)
            .frame(minWidth: 96)
    }

    private func startRecording() {
        onStart()
        recorder.start(onKeys: onKeys, onRemove: onRemove)
    }
}
