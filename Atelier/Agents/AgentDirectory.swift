import AtelierCore
import Foundation
import Observation
import os

/// The agents found on this Mac, shown by the setup and by Settings › Agents.
@Observable
final class AgentDirectory {
    private(set) var statuses: [AgentStatus] = []
    private(set) var isDetecting = false
    private(set) var hasDetected = false

    private static let logger = Logger(subsystem: "local.atelier.Atelier", category: "Agents")

    /// Looks for the agents the first time they are shown.
    func detectOnce() async {
        guard hasDetected == false else { return }
        await detect(reloadingEnvironment: false)
    }

    /// `reloadingEnvironment` reads the login shell again, for a command installed meanwhile.
    func detect(reloadingEnvironment: Bool) async {
        guard isDetecting == false else { return }
        isDetecting = true
        defer { isDetecting = false }
        let environment = await LoginEnvironment.shared.load(reload: reloadingEnvironment)
        statuses = await AgentDetector(environment: environment, home: .homeDirectory).detectAll()
        hasDetected = true
        for status in statuses {
            Self.logger.info("\(status.kind.rawValue, privacy: .public): installed \(status.isInstalled), version \(status.version ?? "?", privacy: .public), sign-in \(String(describing: status.signIn), privacy: .public)")
        }
    }
}
