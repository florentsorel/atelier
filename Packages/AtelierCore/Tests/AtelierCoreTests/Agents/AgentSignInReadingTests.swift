import AtelierCore
import Foundation
import Testing

struct AgentSignInReadingTests {
    @Test func claudeCodeSignedInWithAnAccount() {
        let output = #"{"loggedIn": true, "authMethod": "claude.ai", "subscriptionType": "max"}"#
        #expect(AgentSignInReading.claudeCode(statusOutput: output) == .signedIn(.claudeAccount))
    }

    @Test func claudeCodeSignedInWithAKey() {
        let output = #"{"loggedIn": true, "authMethod": "api_key"}"#
        #expect(AgentSignInReading.claudeCode(statusOutput: output) == .signedIn(.apiKey))
    }

    @Test func claudeCodeSignedInAnotherWay() {
        let output = #"{"loggedIn": true, "authMethod": "bedrock"}"#
        #expect(AgentSignInReading.claudeCode(statusOutput: output) == .signedIn(.other("bedrock")))
    }

    @Test func claudeCodeSignedOut() {
        #expect(AgentSignInReading.claudeCode(statusOutput: #"{"loggedIn": false}"#) == .signedOut)
    }

    @Test func anOlderClaudeCodeSaysNothing() {
        #expect(AgentSignInReading.claudeCode(statusOutput: "error: unknown command 'auth'") == .unknown)
        #expect(AgentSignInReading.claudeCode(statusOutput: "") == .unknown)
    }

    @Test func geminiWithAKeyInTheEnvironment() {
        let signIn = AgentSignInReading.geminiCLI(environment: ["GEMINI_API_KEY": "x"], hasSavedGoogleAccount: false)
        #expect(signIn == .signedIn(.apiKey))
    }

    @Test func geminiWithASavedGoogleAccount() {
        #expect(AgentSignInReading.geminiCLI(environment: [:], hasSavedGoogleAccount: true) == .signedIn(.googleAccount))
    }

    @Test func geminiWithNeither() {
        #expect(AgentSignInReading.geminiCLI(environment: ["GEMINI_API_KEY": ""], hasSavedGoogleAccount: false) == .signedOut)
    }

    @Test func theVersionIsTheFirstNumber() {
        #expect(AgentStatus.version(fromOutput: "2.1.346 (Claude Code)\n") == "2.1.346")
        #expect(AgentStatus.version(fromOutput: "0.60.0") == "0.60.0")
        #expect(AgentStatus.version(fromOutput: "gemini version 1.2\n") == "1.2")
        #expect(AgentStatus.version(fromOutput: "") == nil)
    }
}
