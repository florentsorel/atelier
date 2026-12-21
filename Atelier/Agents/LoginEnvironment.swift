import AtelierCore
import Foundation

/// The environment the user gets in a terminal, read once from their login shell and shared:
/// agents and Git run with it, and the agent detection looks in its `PATH`, so that both find
/// the same commands.
final class LoginEnvironment {
    static let shared = LoginEnvironment()

    private var loaded: [String: String]?
    private var loading: Task<[String: String], Never>?

    /// `reload` reads the shell again, after the user installed a command.
    /// A reload starts a new read even while an older one runs, since that one may have
    /// started before the user installed the command.
    func load(reload: Bool = false) async -> [String: String] {
        if reload == false {
            if let loaded {
                return loaded
            }
            if let loading {
                return await loading.value
            }
        }
        let task = Task {
            let shell = URL(filePath: ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh")
            return await LoginShellEnvironment.load(shell: shell) ?? ProcessInfo.processInfo.environment
        }
        loading = task
        let environment = await task.value
        if loading == task {
            loaded = environment
            loading = nil
        }
        return environment
    }
}
