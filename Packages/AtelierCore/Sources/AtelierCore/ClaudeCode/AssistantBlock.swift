/// A visible part of an assistant message. Thinking blocks are not kept.
public enum AssistantBlock: Sendable, Equatable {
    case text(String)
    case toolUse(ToolUse)
}
