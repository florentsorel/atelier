import AtelierCore
import Foundation
import Testing

struct TerminalLaunchTests {
    private let worktree = URL(filePath: "/tmp/Worktrees/api/feat-x", directoryHint: .isDirectory)

    private func launch(_ environment: [String: String], accountShell: String? = nil, locale: String = "fr_FR") -> TerminalLaunch {
        TerminalLaunch.loginShell(in: worktree, loginEnvironment: environment, accountShell: accountShell, localeIdentifier: locale)
    }

    @Test func theShellOfTheLoginEnvironmentStartsAsALoginShell() {
        let launch = launch(["SHELL": "/opt/homebrew/bin/fish"])

        #expect(launch.executable == URL(filePath: "/opt/homebrew/bin/fish"))
        #expect(launch.argumentZero == "-fish")
        #expect(launch.arguments.isEmpty)
        #expect(launch.directory == worktree)
    }

    @Test func theAccountShellStandsInWhenTheEnvironmentNamesNone() {
        let launch = launch([:], accountShell: "/bin/bash")

        #expect(launch.executable == URL(filePath: "/bin/bash"))
        #expect(launch.environment["SHELL"] == "/bin/bash")
    }

    @Test func zshIsTheShellWhenNothingNamesOne() {
        let launch = launch(["SHELL": "fish"], accountShell: nil)

        #expect(launch.executable == URL(filePath: "/bin/zsh"))
        #expect(launch.argumentZero == "-zsh")
    }

    @Test func theUserVariablesAreKept() {
        let launch = launch(["PATH": "/opt/homebrew/bin:/usr/bin", "ANTHROPIC_API_KEY": "k", "EDITOR": "zed"])

        #expect(launch.environment["PATH"] == "/opt/homebrew/bin:/usr/bin")
        #expect(launch.environment["ANTHROPIC_API_KEY"] == "k")
        #expect(launch.environment["EDITOR"] == "zed")
    }

    @Test func theTerminalDescribesItselfInPlaceOfTheOneTheAppCameFrom() {
        let launch = launch(["TERM": "dumb", "TERM_PROGRAM": "Apple_Terminal", "TERM_SESSION_ID": "w0t0p0", "COLORTERM": "no"])

        #expect(launch.environment["TERM"] == "xterm-256color")
        #expect(launch.environment["COLORTERM"] == "truecolor")
        #expect(launch.environment["TERM_PROGRAM"] == "Atelier")
        #expect(launch.environment["TERM_SESSION_ID"] == nil)
    }

    @Test func variablesOfTheShellThatReadTheEnvironmentAreDropped() {
        let launch = launch(["SHLVL": "2", "OLDPWD": "/", "_": "/usr/bin/env", "PWD": "/Users/me"])

        #expect(launch.environment["SHLVL"] == nil)
        #expect(launch.environment["OLDPWD"] == nil)
        #expect(launch.environment["_"] == nil)
        #expect(launch.environment["PWD"] == worktree.path(percentEncoded: false))
    }

    @Test func aShellWithoutEncodingGetsTheUserLocaleInUTF8() {
        #expect(launch([:]).environment["LANG"] == "fr_FR.UTF-8")
        #expect(launch([:], locale: "").environment["LANG"] == "en_US.UTF-8")
    }

    @Test(arguments: ["LANG", "LC_CTYPE", "LC_ALL"])
    func anEncodingTheUserSetIsKept(variable: String) {
        let launch = launch([variable: "de_DE.UTF-8"])

        #expect(launch.environment[variable] == "de_DE.UTF-8")
        if variable != "LANG" {
            #expect(launch.environment["LANG"] == nil)
        }
    }
}
