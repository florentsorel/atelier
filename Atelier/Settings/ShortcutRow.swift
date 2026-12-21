import AppKit
import AtelierCore
import SwiftUI

/// One shortcut in Settings: its name, its keys to change, and what stands in the way.
struct ShortcutRow: View {
    let slot: ShortcutSlot
    @Bindable var settings: AppSettings
    /// The app's global shortcuts, for the ones another app holds. `nil` where they do not show.
    let globalShortcuts: GlobalShortcuts?
    /// A problem of the saved keys, such as a collision.
    let standingProblem: ShortcutProblem?
    /// A registration problem of a shortcut the row does not register itself, such as the
    /// Voice Lab's.
    var registrationProblem: String?

    @State private var refusal: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent {
                HStack(spacing: 4) {
                    ShortcutRecorder(
                        title: slot.title,
                        keys: keysLabel,
                        pendingKey: slot == .taskNumbers ? "1…9" : "…",
                        onStart: { refusal = nil },
                        onKeys: record,
                        onRemove: remove
                    )
                    Button(action: restoreDefault) {
                        Label {
                            Text("Restore Default", comment: "Button that gives a shortcut its default keys again.")
                        } icon: {
                            Image(systemName: "arrow.counterclockwise")
                        }
                        .labelStyle(.iconOnly)
                    }
                    .buttonStyle(.borderless)
                    .help(String(localized: "Restore Default", comment: "Button that gives a shortcut its default keys again."))
                    .opacity(settings.shortcuts.isDefault(slot) ? 0 : 1)
                    .disabled(settings.shortcuts.isDefault(slot))
                }
            } label: {
                Text(slot.title)
            }
            if let message {
                Label {
                    Text(message)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
                .font(.callout)
                .foregroundStyle(Color(.stateErrorText))
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onChange(of: settings.shortcuts) {
            refusal = nil
        }
    }

    private var keysLabel: String? {
        switch slot {
        case .action(let action):
            return settings.shortcuts.keys(for: action)?.symbols(in: slot.scope)
        case .taskNumbers:
            return settings.shortcuts.taskNumberModifiers.map { $0.symbols + "1…9" }
        }
    }

    private var message: String? {
        refusal ?? standingProblem?.standingMessage ?? takenByAnotherApp ?? registrationProblem
    }

    private var takenByAnotherApp: String? {
        guard let globalShortcuts else { return nil }
        for action in slot.globalActions {
            if let problem = globalShortcuts.problem(for: action), let shortcut = AppShortcuts.global(action) {
                return slot == .taskNumbers ? "\(shortcut.symbols): \(problem.settingsMessage)" : problem.settingsMessage
            }
        }
        return nil
    }

    private func record(_ keys: KeyCombination) {
        if let problem = ShortcutRules.problem(with: keys, for: slot, in: settings.shortcuts) {
            refusal = problem.message(keys: keys)
            NSSound.beep()
            return
        }
        refusal = nil
        switch slot {
        case .action(let action): settings.shortcuts.set(keys, for: action)
        case .taskNumbers: settings.shortcuts.setTaskNumberModifiers(keys.modifiers)
        }
    }

    /// Another shortcut may have taken the default keys meanwhile: they would then collide.
    private func restoreDefault() {
        if let problem = ShortcutRules.problemRestoringDefault(of: slot, in: settings.shortcuts) {
            refusal = problem.message(keys: defaultKeys ?? KeyCombination(.space, []))
            NSSound.beep()
            return
        }
        refusal = nil
        settings.shortcuts.reset(slot)
    }

    private var defaultKeys: KeyCombination? {
        switch slot {
        case .action(let action): action.defaultKeys
        case .taskNumbers: ShortcutKey.digit(1).map { KeyCombination($0, ShortcutSlot.defaultTaskModifiers) }
        }
    }

    private func remove() {
        refusal = nil
        switch slot {
        case .action(let action): settings.shortcuts.set(nil, for: action)
        case .taskNumbers: settings.shortcuts.setTaskNumberModifiers(nil)
        }
    }
}
