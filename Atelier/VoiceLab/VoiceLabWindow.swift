import AtelierCore
import SwiftUI

/// A window to check, during phase 0, hold-to-talk and on-device speech recognition.
struct VoiceLabWindow: View {
    @Bindable private var lab = VoiceLab.shared

    var body: some View {
        Form {
            shortcutSection
            recognitionSection
            tasksSection
            attemptsSection
            journalSection
        }
        .formStyle(.grouped)
        .navigationTitle(String(localized: "Voice Lab", comment: "Title of the Voice Lab window."))
        .task {
            await lab.refreshModelStatus()
        }
    }

    // MARK: Sections

    private var shortcutSection: some View {
        Section {
            Toggle(isOn: $lab.isShortcutEnabled) {
                Text("Listen for the Shortcut", comment: "Voice Lab toggle that registers the global shortcut.")
                Text("Works whichever app is in front and on any Space, without the Accessibility permission.", comment: "Explanation under the shortcut toggle.")
            }
            ShortcutRow(
                slot: .action(.voiceLabHoldToTalk),
                settings: .shared,
                globalShortcuts: nil,
                standingProblem: ShortcutRules.problems(in: AppSettings.shared.shortcuts)[.action(.voiceLabHoldToTalk)]
            )
            if let conflict = lab.shortcut?.knownHoldToTalkConflict {
                Text(conflict)
                    .settingsFooter()
            }
            if let problem = lab.shortcutProblem {
                Label(problem.message, systemImage: "exclamationmark.triangle")
            }
            LabeledContent {
                HStack(spacing: 8) {
                    Text(lab.isKeyDown
                        ? String(localized: "Held", comment: "Voice Lab: the shortcut is held down.")
                        : String(localized: "Up", comment: "Voice Lab: the shortcut is not held."))
                    Text("\(lab.pressCount) presses, \(lab.releaseCount) releases", comment: "Voice Lab: how many times the shortcut was pressed and released.")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            } label: {
                Text("Key", comment: "Voice Lab label for the shortcut's live state.")
            }
        } header: {
            Text("Hold to Talk", comment: "Voice Lab section about the global shortcut.")
        }
    }

    private var recognitionSection: some View {
        Section {
            Picker(selection: $lab.engine) {
                ForEach(RecognitionEngine.allCases, id: \.self) { engine in
                    Text(engine.title).tag(engine)
                }
            } label: {
                Text("Engine", comment: "Voice Lab picker for the speech recognizer.")
                Text(lab.engine.detail)
            }
            Picker(selection: $lab.language) {
                ForEach(VoiceCommandLanguage.allCases, id: \.self) { language in
                    Text(language.title).tag(language)
                }
            } label: {
                Text("Language", comment: "Voice Lab picker for the recognition language.")
            }
            switch lab.engine {
            case .apple:
                LabeledContent {
                    HStack(spacing: 8) {
                        Text(lab.modelStatus.title)
                            .foregroundStyle(.secondary)
                        if lab.modelStatus == .needsDownload {
                            Button {
                                Task { await lab.downloadModel() }
                            } label: {
                                Text("Download", comment: "Voice Lab button that downloads the speech model.")
                            }
                        }
                    }
                } label: {
                    Text("Speech Model", comment: "Voice Lab label for the on-device model status.")
                    Text("Downloaded from Apple once. Recognition then runs on this Mac.", comment: "Explanation under the speech model status.")
                }
            case .parakeet:
                LabeledContent {
                    HStack(spacing: 8) {
                        if case .downloading(let fraction) = lab.parakeetStatus {
                            ProgressView(value: fraction)
                                .frame(width: 80)
                        }
                        Text(lab.parakeetStatus.title)
                            .foregroundStyle(.secondary)
                        if lab.parakeetStatus == .needsDownload {
                            Button {
                                Task { await lab.downloadParakeet() }
                            } label: {
                                Text("Download", comment: "Voice Lab button that downloads the speech model.")
                            }
                        }
                    }
                } label: {
                    Text("Parakeet Model", comment: "Voice Lab label for the Parakeet model status.")
                    Text("About 615 MB, downloaded once from Hugging Face. Recognition then runs on this Mac.", comment: "Explanation under the Parakeet model status.")
                }
            }
            Toggle(isOn: $lab.prefersBuiltInMicrophone) {
                Text("Use the Mac’s Microphone", comment: "Voice Lab toggle that records the built-in microphone instead of the system input.")
                Text("Keeps a Bluetooth headset in its music mode: no three-second switch, better sound.", comment: "Explanation under the built-in microphone toggle.")
            }
            LabeledContent {
                HStack(spacing: 8) {
                    Toggle(isOn: $lab.keepsRecordings) {
                        Text("Keep Recordings", comment: "Voice Lab toggle that saves the audio of each attempt.")
                    }
                    .toggleStyle(.switch)
                    .labelsHidden()
                    Button {
                        lab.showRecordings()
                    } label: {
                        Text("Show in Finder", comment: "Button that opens the folder of saved recordings.")
                    }
                }
            } label: {
                Text("Keep Recordings", comment: "Voice Lab toggle that saves the audio of each attempt.")
                Text("Saves each attempt’s audio and transcript on this Mac, to compare recognizers.", comment: "Explanation under the keep recordings toggle.")
            }
            if lab.engine == .apple {
                Toggle(isOn: $lab.usesFastResults) {
                    Text("Fast Results", comment: "Voice Lab toggle for the recognizer's fast results option.")
                    Text("Asks the recognizer for quicker, less stable text.", comment: "Explanation under the fast results toggle.")
                }
            }
            LabeledContent {
                HStack(spacing: 8) {
                    Text(lab.microphoneAccess.title)
                        .foregroundStyle(.secondary)
                    if lab.microphoneAccess == .denied {
                        Button {
                            lab.openMicrophoneSettings()
                        } label: {
                            Text("Open Privacy Settings", comment: "Button that opens the microphone pane of System Settings.")
                        }
                    }
                }
            } label: {
                Text("Microphone", comment: "Voice Lab label for the microphone permission.")
                Text("Asked the first time you hold the shortcut.", comment: "Explanation under the microphone permission status.")
            }
        } header: {
            Text("Recognition", comment: "Voice Lab section about speech recognition.")
        }
    }

    private var tasksSection: some View {
        Section {
            TextField(text: $lab.taskNamesText) {
                Text("Task Names", comment: "Voice Lab field listing the sample task names.")
                Text("Separated by commas. Voice commands are matched against them.", comment: "Explanation under the task names field.")
            }
            TextField(text: $lab.vocabularyText) {
                Text("Vocabulary", comment: "Voice Lab field listing extra words for the speech recognizer.")
                Text("Separated by commas. Given to the recognizer with the task names, so that jargon is heard as it is said.", comment: "Explanation under the vocabulary field.")
            }
            TextField(text: $lab.typedTranscript, prompt: Text("on toto, rerun the tests", comment: "Placeholder of the typed transcript field: an example voice command in the language of the interface.")) {
                Text("Try a Transcript", comment: "Voice Lab field to type a transcript instead of speaking.")
            }
            if let routing = lab.typedRouting {
                LabeledContent {
                    Text(routing.summary)
                        .textSelection(.enabled)
                } label: {
                    Text("Understood", comment: "Voice Lab label for what the parser understood from the typed transcript.")
                    if case .noTaskUnderstood(let reason) = routing {
                        Text(reason.message)
                    }
                }
                Button {
                    Task { await lab.simulate(lab.typedTranscript) }
                } label: {
                    Text("Play in the Panel", comment: "Voice Lab button that shows the typed transcript in the voice panel.")
                }
                .disabled(lab.session.phase.isCapturing)
            }
        } header: {
            Text("Tasks", comment: "Voice Lab section about the sample tasks and the parser.")
        }
    }

    private var attemptsSection: some View {
        Section {
            if lab.attempts.isEmpty {
                Text("Hold the shortcut and say a command, such as “on toto, rerun the tests”.", comment: "Voice Lab: how to make a first attempt. The example is a voice command in the language of the interface.")
                    .foregroundStyle(.secondary)
            }
            ForEach(lab.attempts) { attempt in
                VoiceAttemptRow(attempt: attempt)
            }
        } header: {
            Text("Attempts", comment: "Voice Lab section listing measured attempts.")
        }
    }

    private var journalSection: some View {
        Section {
            if lab.events.isEmpty {
                Text("Nothing yet.", comment: "Voice Lab: empty journal.")
                    .foregroundStyle(.secondary)
            }
            ForEach(lab.events) { event in
                LabeledContent {
                    Text(event.date, format: .dateTime.hour().minute().second())
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                } label: {
                    Text(event.message)
                        .textSelection(.enabled)
                }
            }
        } header: {
            Text("Journal", comment: "Voice Lab section listing what the app saw.")
        }
    }
}

#Preview {
    VoiceLabWindow()
        .frame(width: 600, height: 700)
}
