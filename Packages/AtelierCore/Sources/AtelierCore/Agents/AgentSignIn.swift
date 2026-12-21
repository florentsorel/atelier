/// Whether an agent's command has an account or a key to work with. The app never signs in for
/// the user and never reads the credentials: it asks the agent, or looks for their presence.
public enum AgentSignIn: Hashable, Sendable {
    case signedIn(AgentSignInMethod?)
    case signedOut
    /// The agent could not tell, for instance a version without a status command.
    case unknown
}
