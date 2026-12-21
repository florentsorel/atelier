/// How an agent is signed in.
public enum AgentSignInMethod: Hashable, Sendable {
    /// A Claude subscription, signed in with `claude`.
    case claudeAccount
    /// A Google account, signed in with `gemini`.
    case googleAccount
    /// A key in the environment, such as `ANTHROPIC_API_KEY` or `GEMINI_API_KEY`.
    case apiKey
    /// A method the app does not know by name, as the agent reports it.
    case other(String)
}
