import AtelierCore
import Testing

struct SetupStepTests {
    @Test func theProjectsComeBeforeTheAgents() {
        #expect(SetupStep.allCases == [.projects, .agents])
        #expect(SetupStep.projects.next == .agents)
        #expect(SetupStep.agents.next == nil)
        #expect(SetupStep.agents.previous == .projects)
        #expect(SetupStep.projects.previous == nil)
    }

    @Test func theSetupShowsAtTheFirstLaunchOnly() {
        #expect(SetupStep.isNeededAtLaunch(wasCompletedOrSkipped: false, taskCount: 0))
        #expect(SetupStep.isNeededAtLaunch(wasCompletedOrSkipped: true, taskCount: 0) == false)
    }

    @Test func aUserWhoAlreadyHasTasksIsNotAskedAtLaunch() {
        #expect(SetupStep.isNeededAtLaunch(wasCompletedOrSkipped: false, taskCount: 3) == false)
    }
}
