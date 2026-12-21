/// The steps of the setup the app shows at first launch, and again from Settings.
public enum SetupStep: Int, CaseIterable, Hashable, Sendable {
    case projects
    case agents

    public var next: SetupStep? {
        SetupStep(rawValue: rawValue + 1)
    }

    public var previous: SetupStep? {
        SetupStep(rawValue: rawValue - 1)
    }

    /// The plan shows the setup at first launch, when there is no project and no task yet. A
    /// user who finished or skipped it once reaches it from Settings.
    public static func isNeededAtLaunch(wasCompletedOrSkipped: Bool, taskCount: Int) -> Bool {
        wasCompletedOrSkipped == false && taskCount == 0
    }
}
