import Foundation

/// Reads an agent's sign-in state from what the agent reports, without its credentials.
public enum AgentSignInReading {
    /// Reads `claude auth status --json`: `{"loggedIn": true, "authMethod": "claude.ai", ...}`.
    /// Output that is not this JSON, from a version without the command, says nothing.
    public static func claudeCode(statusOutput: String) -> AgentSignIn {
        guard let data = statusOutput.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let loggedIn = object["loggedIn"] as? Bool
        else { return .unknown }
        guard loggedIn else { return .signedOut }
        let method: AgentSignInMethod? = switch object["authMethod"] as? String {
        case nil: nil
        case "claude.ai": .claudeAccount
        case let other? where other.localizedCaseInsensitiveContains("key"): .apiKey
        case let other?: .other(other)
        }
        return .signedIn(method)
    }

    /// Gemini CLI has no status command. It works with a key in the environment, or with the
    /// Google account it saved after its own sign-in.
    public static func geminiCLI(environment: [String: String], hasSavedGoogleAccount: Bool) -> AgentSignIn {
        let keys = ["GEMINI_API_KEY", "GOOGLE_API_KEY"]
        if keys.contains(where: { environment[$0]?.isEmpty == false }) {
            return .signedIn(.apiKey)
        }
        return hasSavedGoogleAccount ? .signedIn(.googleAccount) : .signedOut
    }

    /// Where Gemini CLI saves the Google account it signed in with.
    public static func geminiSavedAccount(home: URL) -> URL {
        home.appending(path: ".gemini/oauth_creds.json", directoryHint: .notDirectory)
    }
}
