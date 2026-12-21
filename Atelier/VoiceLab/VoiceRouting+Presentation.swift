import AtelierCore
import Foundation

extension VoiceRouting.NoTaskReason {
    var message: String {
        switch self {
        case .noTaskMentioned:
            String(localized: "Start with the task: “on toto, …” or “sur toto, …”.", comment: "Voice panel: the transcript names no task.")
        case .unknownTask(let heard):
            String(localized: "No task is called “\(heard)”.", comment: "Voice panel: the task heard matches no task. The argument is the word heard.")
        case .ambiguousTask(let heard, let candidates):
            String(
                localized: "“\(heard)” could be \(candidates.formatted(.list(type: .or))). Say the full name.",
                comment: "Voice panel: several tasks match. The first argument is the word heard, the second lists task names."
            )
        case .noInstruction(let taskName):
            String(localized: "Say what \(taskName) should do after its name.", comment: "Voice panel: a task was named without instruction. The argument is the task name.")
        }
    }
}

extension VoiceRouting {
    var summary: String {
        switch self {
        case .command(let command):
            String(localized: "\(command.taskName): \(command.instruction)", comment: "Voice Lab: an understood command. The first argument is the task, the second the instruction.")
        case .noTaskUnderstood:
            String(localized: "No task understood", comment: "Voice Lab: the transcript did not lead to a task.")
        }
    }
}
