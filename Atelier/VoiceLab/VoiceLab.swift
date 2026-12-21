import AppKit
import AtelierCore
import Observation
import os

/// Runs the phase 0 check on push-to-talk: a global shortcut held from any app, on-device speech
/// recognition, a parser that finds the task, and a floating panel to confirm. Nothing is sent to
/// an agent.
@Observable
final class VoiceLab {
    static let shared = VoiceLab()

    // MARK: Settings

    /// Saved, so that the shortcut is registered again at the next launch, also when macOS relaunches
    /// the app after a permission change.
    var isShortcutEnabled: Bool {
        didSet {
            defaults.set(isShortcutEnabled, forKey: Self.shortcutEnabledKey)
            updateShortcutRegistration()
        }
    }

    /// The hold-to-talk keys, changed in Settings › Shortcuts.
    var shortcut: KeyCombination? {
        AppShortcuts.voiceLabHoldToTalk
    }

    var language: VoiceCommandLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Self.languageKey)
            Task { await refreshModelStatus() }
        }
    }

    /// Which recognizer turns speech into text. Saved.
    var engine: RecognitionEngine {
        didSet {
            defaults.set(engine.rawValue, forKey: Self.engineKey)
            if engine == .parakeet {
                Task { await prepareParakeet() }
            }
        }
    }

    /// Records the Mac's own microphone even when a headset is the system input. Saved.
    var prefersBuiltInMicrophone: Bool {
        didSet { defaults.set(prefersBuiltInMicrophone, forKey: Self.builtInMicrophoneKey) }
    }

    /// Keeps the audio of each attempt on this Mac, next to what was heard, to compare recognizers.
    var keepsRecordings = false

    /// Asks the recognizer for faster, less stable results.
    var usesFastResults = true

    var taskNamesText = "toto, atelier, atelier-core, billing-api, docs"

    /// Words of the trade said in English inside a French sentence, which a French model would
    /// otherwise turn into French words ("README" heard as "redmi").
    var vocabularyText = "README, pull request, commit, push, merge, build, branch, review, lint, deploy"

    var typedTranscript = ""

    // MARK: State

    private(set) var session = PushToTalkSession()
    private(set) var shortcutProblem: GlobalHotKeyError?
    private(set) var isKeyDown = false
    private(set) var pressCount = 0
    private(set) var releaseCount = 0
    /// The latest microphone levels, oldest first, for the panel's meter.
    private(set) var levels: [Float] = Array(repeating: 0, count: VoiceLab.levelHistoryCount)
    private(set) var listeningSince: Date?
    private(set) var modelStatus: SpeechModelStatus = .checking
    private(set) var parakeetStatus: SpeechModelStatus = ParakeetTranscriber.isDownloaded ? .installed : .needsDownload
    private(set) var microphoneAccess = MicrophoneAccess.current
    private(set) var attempts: [VoiceAttempt] = []
    private(set) var events: [VoiceLabEvent] = []

    var taskNames: [String] {
        taskNamesText
            .split(whereSeparator: { $0 == "," || $0.isNewline })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.isEmpty == false }
    }

    var vocabulary: [String] {
        vocabularyText
            .split(whereSeparator: { $0 == "," || $0.isNewline })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.isEmpty == false }
    }

    var parser: VoiceCommandParser {
        VoiceCommandParser(taskNames: taskNames, language: language)
    }

    var typedRouting: VoiceRouting? {
        typedTranscript.allSatisfy(\.isWhitespace) ? nil : parser.route(typedTranscript)
    }

    @ObservationIgnored private var hotKey: GlobalHotKey?
    @ObservationIgnored private let transcriber = VoiceTranscriber()
    @ObservationIgnored private let parakeet = ParakeetTranscriber()
    @ObservationIgnored private var panel: VoicePanelController?
    @ObservationIgnored private var capture: Task<Void, Never>?
    @ObservationIgnored private var pressedAt: ContinuousClock.Instant?
    @ObservationIgnored private var pressToRecording: Duration?
    @ObservationIgnored private var isSimulating = false
    @ObservationIgnored private var updates: Task<Void, Never>?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var recordingURL: URL?
    /// Counts the attempts, so that a result or a timer of an older attempt never acts on a newer one.
    @ObservationIgnored private var attempt = 0
    /// The engine an attempt started with, which finishes it even if the picker changed meanwhile.
    @ObservationIgnored private var attemptEngine = RecognitionEngine.apple
    @ObservationIgnored private var listeningLimit: Task<Void, Never>?

    private static let shortcutEnabledKey = "VoiceLab.shortcutEnabled"
    private static let languageKey = "VoiceLab.language"
    private static let builtInMicrophoneKey = "VoiceLab.prefersBuiltInMicrophone"
    private static let engineKey = "VoiceLab.engine"
    private static let maximumEvents = 200
    /// Ends an attempt whose key release never arrived (screen locked, secure input), which would
    /// otherwise keep the microphone open.
    private static let maximumListening = Duration.seconds(60)
    static let levelHistoryCount = 24
    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "VoiceLab")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isShortcutEnabled = defaults.bool(forKey: Self.shortcutEnabledKey)
        Self.moveSavedShortcut(from: defaults)
        prefersBuiltInMicrophone = defaults.object(forKey: Self.builtInMicrophoneKey) as? Bool ?? true
        language = defaults.string(forKey: Self.languageKey).flatMap(VoiceCommandLanguage.init(rawValue:)) ?? .french
        engine = defaults.string(forKey: Self.engineKey).flatMap(RecognitionEngine.init(rawValue:)) ?? .apple
        updates = Task { [weak self, transcriber, parakeet] in
            await withDiscardingTaskGroup { group in
                group.addTask {
                    for await update in transcriber.updates {
                        await self?.handle(update)
                    }
                }
                group.addTask {
                    for await update in parakeet.updates {
                        await self?.handle(update)
                    }
                }
            }
        }
        if engine == .parakeet {
            Task { await prepareParakeet() }
        }
    }

    // MARK: Shortcut

    /// Before Settings had a Shortcuts tab, the lab saved its key under `VoiceLab.shortcut`, as
    /// one of four choices with Space. It moves into Settings once. This can go when the Voice
    /// Lab does, at the end of phase 0's spikes.
    private static func moveSavedShortcut(from defaults: UserDefaults) {
        let oldKey = "VoiceLab.shortcut"
        guard let saved = defaults.string(forKey: oldKey) else { return }
        defaults.removeObject(forKey: oldKey)
        let modifiers: KeyModifiers? = switch saved {
        case "optionSpace": .option
        case "shiftOptionSpace": [.shift, .option]
        case "controlOptionSpace": [.control, .option]
        case "commandOptionSpace": [.option, .command]
        default: nil
        }
        guard let modifiers else { return }
        let keys = KeyCombination(.space, modifiers)
        let settings = AppSettings.shared
        if ShortcutRules.problem(with: keys, for: .action(.voiceLabHoldToTalk), in: settings.shortcuts) == nil {
            settings.shortcuts.set(keys, for: .voiceLabHoldToTalk)
        }
    }

    /// Registers the saved shortcut at launch, before any window opens, and registers it again
    /// when its keys change in Settings. While the user records a shortcut, the lab lets it go.
    func registerSavedShortcut() {
        if isShortcutEnabled {
            updateShortcutRegistration()
        }
        followShortcutSettings()
    }

    private func followShortcutSettings() {
        withObservationTracking {
            _ = shortcut
            _ = ShortcutRecording.shared.isActive
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                if self.isShortcutEnabled {
                    self.updateShortcutRegistration()
                }
                self.followShortcutSettings()
            }
        }
    }

    private func updateShortcutRegistration() {
        if isKeyDown {
            keyReleased()
        }
        hotKey?.unregister()
        hotKey = nil
        shortcutProblem = nil
        guard isShortcutEnabled, ShortcutRecording.shared.isActive == false, let shortcut else {
            record(String(localized: "Unregistered the shortcut.", comment: "Voice Lab journal line."))
            return
        }
        do {
            hotKey = try GlobalHotKey(
                keyCode: UInt32(shortcut.key.keyCode),
                modifiers: shortcut.carbonModifiers,
                onPress: { [weak self] in self?.keyPressed() },
                onRelease: { [weak self] in self?.keyReleased() }
            )
            record(String(localized: "Registered \(shortcut.symbols).", comment: "Voice Lab journal line. The argument is a shortcut such as ⌥Space."))
        } catch {
            shortcutProblem = error
            record(String(localized: "Could not register \(shortcut.symbols): \(error.message)", comment: "Voice Lab journal line. The first argument is a shortcut, the second the reason."))
        }
    }

    private func keyPressed() {
        let frontmost = NSWorkspace.shared.frontmostApplication?.localizedName ?? "?"
        if isKeyDown == false {
            pressCount += 1
            record(String(localized: "Shortcut pressed, \(frontmost) in front.", comment: "Voice Lab journal line. The argument is the name of the frontmost app."))
        }
        isKeyDown = true
        apply(.keyPressed)
    }

    private func keyReleased() {
        releaseCount += 1
        isKeyDown = false
        record(String(localized: "Shortcut released.", comment: "Voice Lab journal line."))
        apply(.keyReleased)
    }

    // MARK: Panel decisions

    func confirm() {
        guard case .understood(let command, _) = session.phase else { return }
        apply(.confirmed)
        record(String(
            localized: "Confirmed on screen: \(command.taskName), “\(command.instruction)”. The lab sends nothing.",
            comment: "Voice Lab journal line. The first argument is a task name, the second the instruction."
        ))
        let confirmedAttempt = attempt
        Task {
            try? await Task.sleep(for: .seconds(2))
            if attempt == confirmedAttempt, case .confirmed = session.phase {
                apply(.cancelled)
            }
        }
    }

    func cancel() {
        apply(.cancelled)
    }

    // MARK: State machine

    private func apply(_ event: PushToTalkEvent) {
        let effect = session.apply(event)
        updatePanel()
        guard let effect, isSimulating == false else { return }
        switch effect {
        case .startCapture:
            attempt += 1
            let current = attempt
            pressedAt = .now
            pressToRecording = nil
            capture = Task { await startCapture(attempt: current) }
            limitListening(of: current)
        case .finishCapture:
            listeningLimit?.cancel()
            let current = attempt
            let releasedAt = ContinuousClock.now
            let started = capture
            Task {
                await started?.value
                await finishCapture(attempt: current, releasedAt: releasedAt)
            }
        case .cancelCapture:
            listeningLimit?.cancel()
            let current = attempt
            let started = capture
            Task {
                await started?.value
                guard attempt == current else { return }
                await transcriber.cancel()
                await parakeet.cancel()
                listeningSince = nil
            }
        }
    }

    private func limitListening(of current: Int) {
        listeningLimit?.cancel()
        listeningLimit = Task {
            try? await Task.sleep(for: Self.maximumListening)
            guard Task.isCancelled == false, attempt == current, case .listening = session.phase else { return }
            record(String(localized: "Stopped listening after a minute: the shortcut's release never arrived.", comment: "Voice Lab journal line."))
            isKeyDown = false
            apply(.keyReleased)
        }
    }

    private func startCapture(attempt current: Int) async {
        if microphoneAccess == .notDetermined {
            record(String(localized: "Asking for the microphone.", comment: "Voice Lab journal line."))
            microphoneAccess = await MicrophoneAccess.request()
            record(String(localized: "Microphone: \(microphoneAccess.title).", comment: "Voice Lab journal line. The argument is the permission status."))
            guard attempt == current else { return }
            // The prompt took the key's release with it: the user answered instead of speaking.
            guard microphoneAccess == .granted, case .listening = session.phase else {
                apply(.failed(microphoneAccess == .granted ? .nothingHeard : .microphoneDenied))
                return
            }
        }
        guard microphoneAccess == .granted else {
            apply(.failed(.microphoneDenied))
            return
        }
        do {
            let device = prefersBuiltInMicrophone ? (AudioInputDevice.builtIn ?? AudioInputDevice.systemDefault) : AudioInputDevice.systemDefault
            recordingURL = keepsRecordings ? newRecordingURL() : nil
            attemptEngine = engine
            switch engine {
            case .apple:
                try await transcriber.start(locale: language.locale, contextualStrings: parser.recognitionHints + vocabulary, fastResults: usesFastResults, device: device, savingTo: recordingURL)
            case .parakeet:
                try await parakeet.start(language: language, vocabulary: taskNames + vocabulary, device: device, savingTo: recordingURL)
            }
            guard attempt == current else { return }
            listeningSince = .now
            if let pressedAt {
                pressToRecording = .now - pressedAt
            }
            let microphone = device?.name ?? "?"
            record(String(localized: "Recording from \(microphone).", comment: "Voice Lab journal line. The argument is the name of the microphone, such as MacBook Pro Microphone."))
        } catch {
            guard attempt == current else { return }
            record(String(localized: "Could not listen: \(PushToTalkFailure(error).message)", comment: "Voice Lab journal line. The argument is the reason."))
            apply(.failed(PushToTalkFailure(error)))
        }
    }

    private func finishCapture(attempt current: Int, releasedAt: ContinuousClock.Instant) async {
        guard attempt == current, case .recognizing = session.phase else { return }
        let engine = attemptEngine
        do {
            let transcript = switch engine {
            case .apple: try await transcriber.finish()
            case .parakeet: try await parakeet.finish()
            }
            guard attempt == current else { return }
            let latency = ContinuousClock.now - releasedAt
            listeningSince = nil
            let routing = parser.route(transcript)
            apply(.finished(transcript: transcript, routing: routing))
            guard transcript.isEmpty == false else { return }
            saveTranscriptNextToRecording(transcript)
            attempts.insert(VoiceAttempt(
                date: .now,
                engine: engine,
                language: language,
                usesFastResults: usesFastResults,
                transcript: transcript,
                routing: routing,
                pressToRecording: pressToRecording,
                releaseToFinalText: latency
            ), at: 0)
            record(String(
                localized: "Heard “\(transcript)” \(latency.formatted(.units(allowed: [.milliseconds]))) after the release.",
                comment: "Voice Lab journal line. The first argument is the transcript, the second a duration."
            ))
        } catch {
            guard attempt == current else { return }
            listeningSince = nil
            apply(.failed(PushToTalkFailure(error)))
        }
    }

    // MARK: Recordings

    static var recordingsFolder: URL {
        URL.cachesDirectory.appending(components: "local.atelier.Atelier", "Voice Lab Recordings", directoryHint: .isDirectory)
    }

    func showRecordings() {
        try? FileManager.default.createDirectory(at: Self.recordingsFolder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(Self.recordingsFolder)
    }

    private func newRecordingURL() -> URL? {
        do {
            try FileManager.default.createDirectory(at: Self.recordingsFolder, withIntermediateDirectories: true)
        } catch {
            record(String(localized: "Could not create the recordings folder: \(error.localizedDescription)", comment: "Voice Lab journal line. The argument is the reason."))
            return nil
        }
        let name = Date.now.formatted(.verbatim("\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits) \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)).\(minute: .twoDigits).\(second: .twoDigits)", timeZone: .current, calendar: .current))
        return Self.recordingsFolder.appending(component: "\(name) \(language.rawValue).wav")
    }

    /// Writes the transcript next to the audio, with the same name.
    private func saveTranscriptNextToRecording(_ transcript: String) {
        guard let recordingURL else { return }
        guard FileManager.default.fileExists(atPath: recordingURL.path(percentEncoded: false)) else {
            record(String(localized: "The recording could not be written.", comment: "Voice Lab journal line."))
            return
        }
        let textURL = recordingURL.deletingPathExtension().appendingPathExtension("txt")
        try? Data((transcript + "\n").utf8).write(to: textURL)
        record(String(localized: "Saved the recording as “\(recordingURL.lastPathComponent)”.", comment: "Voice Lab journal line. The argument is a file name."))
    }

    private func handle(_ update: VoiceTranscriber.Update) {
        switch update {
        case .partial(let text):
            apply(.heard(partial: text))
        case .level(let value):
            pushLevel(value)
        }
    }

    // MARK: Simulation

    /// Plays the panel's steps with a typed transcript instead of the microphone, to check the
    /// panel's look without speaking.
    func simulate(_ transcript: String) async {
        guard session.phase.isCapturing == false else { return }
        isSimulating = true
        defer { isSimulating = false }
        apply(.keyPressed)
        listeningSince = .now
        var partial = ""
        for word in transcript.split(separator: " ") {
            partial += partial.isEmpty ? String(word) : " \(word)"
            for _ in 0..<4 {
                pushLevel(Float.random(in: 0.2...0.9))
            }
            apply(.heard(partial: partial))
            try? await Task.sleep(for: .milliseconds(450))
        }
        pushLevel(0)
        apply(.keyReleased)
        try? await Task.sleep(for: .milliseconds(300))
        listeningSince = nil
        apply(.finished(transcript: transcript, routing: parser.route(transcript)))
    }

    // MARK: Model and permissions

    func refreshModelStatus() async {
        modelStatus = .checking
        modelStatus = await SpeechModelCatalog.status(for: language.locale)
        microphoneAccess = MicrophoneAccess.current
    }

    func downloadModel() async {
        let language = language
        record(String(localized: "Downloading the \(language.title) speech model.", comment: "Voice Lab journal line. The argument is a language name."))
        modelStatus = .downloading(fractionCompleted: 0)
        let started = ContinuousClock.now
        do {
            try await SpeechModelCatalog.download(for: language.locale) { [weak self] fraction in
                if case .downloading = self?.modelStatus {
                    self?.modelStatus = .downloading(fractionCompleted: fraction)
                }
            }
            let elapsed = ContinuousClock.now - started
            record(String(
                localized: "Downloaded the \(language.title) speech model in \(elapsed.formatted(.units(allowed: [.seconds]))).",
                comment: "Voice Lab journal line. The first argument is a language name, the second a duration."
            ))
        } catch {
            record(String(localized: "The download failed: \(error.localizedDescription)", comment: "Voice Lab journal line. The argument is the reason."))
        }
        await refreshModelStatus()
    }

    func downloadParakeet() async {
        record(String(localized: "Downloading the Parakeet model.", comment: "Voice Lab journal line."))
        parakeetStatus = .downloading(fractionCompleted: 0)
        let started = ContinuousClock.now
        do {
            try await ParakeetTranscriber.download { [weak self] fraction in
                Task { @MainActor in
                    if case .downloading = self?.parakeetStatus {
                        self?.parakeetStatus = .downloading(fractionCompleted: fraction)
                    }
                }
            }
            let elapsed = ContinuousClock.now - started
            record(String(localized: "Downloaded the Parakeet model in \(elapsed.formatted(.units(allowed: [.seconds]))).", comment: "Voice Lab journal line. The argument is a duration."))
            parakeetStatus = .installed
            await prepareParakeet()
        } catch {
            parakeetStatus = .failed(reason: PushToTalkFailure(error).message)
            record(String(localized: "The download failed: \(PushToTalkFailure(error).message)", comment: "Voice Lab journal line. The argument is the reason."))
        }
    }

    /// Loads Parakeet into memory ahead of the first press, which would otherwise wait for it.
    private func prepareParakeet() async {
        guard ParakeetTranscriber.isDownloaded else { return }
        let started = ContinuousClock.now
        do {
            try await parakeet.prepare()
            let elapsed = ContinuousClock.now - started
            record(String(localized: "Loaded Parakeet in \(elapsed.formatted(.units(allowed: [.seconds, .milliseconds]))).", comment: "Voice Lab journal line. The argument is a duration."))
        } catch {
            parakeetStatus = .failed(reason: PushToTalkFailure(error).message)
        }
    }

    func openMicrophoneSettings() {
        guard let url = MicrophoneAccess.privacySettingsURL else { return }
        NSWorkspace.shared.open(url)
    }

    // MARK: Private

    private func updatePanel() {
        if session.phase == .idle {
            panel?.hide()
            return
        }
        let panel = panel ?? VoicePanelController(lab: self)
        self.panel = panel
        panel.show(takingKeyFocus: session.phase.isCapturing == false)
    }

    private func pushLevel(_ value: Float) {
        levels.removeFirst()
        levels.append(value)
    }

    private func record(_ message: String) {
        Self.logger.info("\(message, privacy: .private)")
        events.insert(VoiceLabEvent(date: .now, message: message), at: 0)
        if events.count > Self.maximumEvents {
            events.removeLast(events.count - Self.maximumEvents)
        }
    }
}
