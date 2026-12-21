import AtelierCore
import Foundation
import Observation
import os

/// The user's settings, in one place, saved in the app's defaults as soon as they change.
@Observable
final class AppSettings {
    static let shared = AppSettings()

    var projectFolders: ProjectFolders {
        didSet { defaults.set(projectFolders.paths, forKey: Keys.projectFolders) }
    }

    /// The agent a new task runs. Version 1 drives Claude Code only.
    var defaultAgent: AgentKind {
        didSet { defaults.set(defaultAgent.rawValue, forKey: Keys.defaultAgent) }
    }

    var shortcuts: ShortcutBindings {
        didSet { saveShortcuts() }
    }

    /// The size of the text in every terminal. Bigger, Smaller and Actual Size change it.
    var terminalTextSize: TerminalTextSize {
        didSet { defaults.set(terminalTextSize.points, forKey: Keys.terminalTextSize) }
    }

    /// The user finished or skipped the setup once: it no longer opens at launch.
    var isSetupDone: Bool {
        didSet { defaults.set(isSetupDone, forKey: Keys.setupDone) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    private enum Keys {
        static let projectFolders = "Settings.projectFolders"
        static let defaultAgent = "Settings.defaultAgent"
        static let shortcuts = "Settings.shortcuts"
        static let setupDone = "Settings.setupDone"
        static let terminalTextSize = "Settings.terminalTextSize"
    }

    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "Settings")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        projectFolders = ProjectFolders(paths: defaults.stringArray(forKey: Keys.projectFolders) ?? [])
        let savedAgent = defaults.string(forKey: Keys.defaultAgent).flatMap(AgentKind.init(rawValue:))
        defaultAgent = savedAgent.flatMap { $0.canBeDriven ? $0 : nil } ?? .claudeCode
        isSetupDone = defaults.bool(forKey: Keys.setupDone)
        shortcuts = Self.loadShortcuts(from: defaults)
        let savedTextSize = defaults.double(forKey: Keys.terminalTextSize)
        terminalTextSize = savedTextSize > 0 ? TerminalTextSize(points: savedTextSize) : .standard
    }

    private static func loadShortcuts(from defaults: UserDefaults) -> ShortcutBindings {
        guard let data = defaults.data(forKey: Keys.shortcuts) else { return .standard }
        do {
            return try JSONDecoder().decode(ShortcutBindings.self, from: data)
        } catch {
            logger.error("The saved shortcuts could not be read, using the defaults: \(String(describing: error), privacy: .public)")
            return .standard
        }
    }

    private func saveShortcuts() {
        do {
            defaults.set(try JSONEncoder().encode(shortcuts), forKey: Keys.shortcuts)
        } catch {
            Self.logger.error("The shortcuts could not be saved: \(String(describing: error), privacy: .public)")
        }
    }
}
