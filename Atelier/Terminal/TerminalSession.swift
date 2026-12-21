import AppKit
import AtelierCore
import Observation
import SwiftTerm
import os

/// The terminal of one task: its shell, and the view that shows it wherever the widget is,
/// docked in the main window or in a window of its own. The view holds the screen and the
/// scrollback, so it moves from one place to the other rather than being made again.
@Observable
final class TerminalSession {
    enum Status: Equatable {
        case notStarted
        case starting
        case running
        case ended(TerminalEnding)
        case failed(TerminalProcessError)
    }

    let taskID: TaskID
    private(set) var status: Status = .notStarted

    @ObservationIgnored let view: AtelierTerminalView
    @ObservationIgnored private let makeLaunch: () async -> TerminalLaunch
    @ObservationIgnored private var process: TerminalProcess?
    /// Keystrokes and size changes, in the order they happened, for the running shell.
    @ObservationIgnored private var input: AsyncStream<Input>.Continuation?
    @ObservationIgnored private var wantsFocus = false

    private enum Input {
        case bytes([UInt8])
        case resize(TerminalSize)
    }

    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "Terminal")

    init(taskID: TaskID, taskName: String, textSize: TerminalTextSize, makeLaunch: @escaping () async -> TerminalLaunch) {
        self.taskID = taskID
        self.makeLaunch = makeLaunch
        view = AtelierTerminalView(textSize: textSize)
        view.terminalDelegate = self
        rename(taskName)
    }

    var isRunning: Bool {
        status == .running
    }

    func rename(_ taskName: String) {
        view.accessibilityName = String(localized: "Terminal of \(taskName)", comment: "VoiceOver name of a task's terminal. The argument is the task name.")
    }

    /// The command that runs in front of the shell, if any.
    func foregroundJob() async -> TerminalJob? {
        await process?.foregroundJob()
    }

    /// The commands the shell runs, in front or in the background: ending the terminal stops
    /// them.
    func jobs() async -> [TerminalJob] {
        await process?.jobs() ?? []
    }

    // MARK: Showing

    /// Called by the view that hosts the terminal once it is in a window: the shell starts the
    /// first time the terminal is seen, at the size it is shown.
    func hostDidMove(to window: NSWindow?) {
        guard let window else { return }
        if status == .notStarted {
            start()
        }
        if wantsFocus {
            wantsFocus = false
            window.makeFirstResponder(view)
        }
    }

    /// Gives the terminal the keyboard, now if it is in a window, else as soon as it is shown.
    func focus() {
        if let window = view.window {
            window.makeFirstResponder(view)
        } else {
            wantsFocus = true
        }
    }

    // MARK: Actions

    /// Empties the scrollback. At the shell's prompt, the shell also clears the screen and
    /// draws its prompt again, keeping what the user was typing; a program in front keeps its
    /// screen.
    func clear() {
        view.clearScrollback()
        Task {
            guard isRunning, await foregroundJob() == nil else { return }
            input?.yield(.bytes([0x0C]))
        }
    }

    func showFind() {
        let item = NSMenuItem()
        item.tag = NSTextFinder.Action.showFindInterface.rawValue
        view.performTextFinderAction(item)
    }

    func apply(_ textSize: TerminalTextSize) {
        view.apply(textSize)
    }

    /// Starts a new shell after the last one ended or could not start. The screen keeps what
    /// the last one printed.
    func startAgain() {
        switch status {
        case .ended, .failed:
            view.feed(text: "\r\n")
            start()
        case .notStarted, .starting, .running:
            break
        }
    }

    /// Ends the shell and what it runs. A shell still being prepared is never started.
    func end() async {
        guard let process else { return }
        self.process = nil
        input?.finish()
        input = nil
        _ = await process.terminate()
    }

    /// Whether the user types into this terminal now.
    var hasKeyboard: Bool {
        guard let window = view.window else { return false }
        return window.isKeyWindow && window.firstResponder === view
    }

    /// Interrupts the command in front of the shell, as Control-C does.
    func interrupt() {
        input?.yield(.bytes([0x03]))
    }

    // MARK: Private

    private func start() {
        let process = TerminalProcess()
        self.process = process
        status = .starting
        let (inputs, continuation) = AsyncStream.makeStream(of: Input.self)
        input = continuation
        Task {
            let launch = await makeLaunch()
            guard self.process === process else { return }
            let output: TerminalOutput
            do throws(TerminalProcessError) {
                output = try await process.start(launch, size: currentSize)
            } catch {
                guard error != .endedBeforeStart else { return }
                Self.logger.error("The terminal of task \(self.taskID, privacy: .public) could not start: \(String(describing: error), privacy: .public)")
                status = .failed(error)
                return
            }
            status = .running
            Task {
                for await item in inputs {
                    switch item {
                    case .bytes(let bytes): await process.write(bytes)
                    case .resize(let size): await process.resize(size)
                    }
                }
            }
            await Self.show(output, with: view.feedSender)
            let ending = await process.waitForEnding() ?? .lost
            continuation.finish()
            guard self.process === process else { return }
            status = .ended(ending)
        }
    }

    /// SwiftTerm parses output on any thread, under its own lock, so the main actor only
    /// draws. The next output is read once this one is parsed, which paces the shell.
    @concurrent
    private static func show(_ output: TerminalOutput, with sender: TerminalFeedSender) async {
        for await chunk in output {
            sender.feed(byteArray: chunk[...])
        }
    }

    private var currentSize: TerminalSize {
        guard let dimensions = view.terminalInputStateSnapshot()?.dimensions else { return .standard }
        return TerminalSize(columns: dimensions.cols, rows: dimensions.rows)
    }
}

extension TerminalSession: TerminalViewDelegate {
    func send(source: TerminalView, data: ArraySlice<UInt8>) {
        input?.yield(.bytes(Array(data)))
    }

    func sizeChanged(source: TerminalView, newCols: Int, newRows: Int) {
        input?.yield(.resize(TerminalSize(columns: newCols, rows: newRows)))
    }

    func setTerminalTitle(source: TerminalView, title: String) {}

    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}

    func scrolled(source: TerminalView, position: Double) {}

    func rangeChanged(source: TerminalView, startY: Int, endY: Int) {}
}
