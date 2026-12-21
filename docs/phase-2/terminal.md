# Phase 2, step 6: the terminal widget

Which terminal library the terminal widget uses, and why. Checked on macOS 27.2 with Xcode 27, December 2026.

## Decision

**SwiftTerm 1.99.6** (https://github.com/migueldeicaza/SwiftTerm), pinned with `exactVersion` in the Xcode project. The app owns the pseudo-terminal and the shell process (`TerminalProcess` in the core); SwiftTerm only parses the output, draws it and turns key presses into bytes.

## The criteria

| Criterion | SwiftTerm 1.99.6 | libghostty |
| --- | --- | --- |
| Swift 6, macOS 26 | Swift package, Swift 6 language mode, tools 6.2. Builds with no warning in our Swift 6 target. | A Zig library behind a C API. The official build is libghostty-vt only: VT parsing, no renderer, shipped as an xcframework on the `tip` release. |
| Maintenance | Active, one main maintainer, frequent releases (1.99.6 on 2026-12-08). | Active, but the embedding API is unstable. The full GhosttyKit embedding is packaged by the community (`loeschg/GhosttyKit`), not by Ghostty. A pure Swift renderer was announced as coming soon in July 2026. |
| License | MIT. | MIT. |
| CI without extra toolchains | Plain Swift package. Its build tool plugin, `SwiftTermBuildInfoPlugin`, must be trusted: Xcode asks once ("Trust & Enable"), and `xcodebuild` needs `-skipPackagePluginValidation`, with `-onlyUsePackageVersionsFromResolvedFile` so that it runs only the revision pinned in `Package.resolved`. The plugin runs `git` on SwiftTerm's own checkout to write build information and a terminfo table, nothing else. | Needs Zig to build from source, or a prebuilt xcframework, plus resource bundles (terminfo) and Metal and Carbon link flags for GhosttyKit. |
| Binary size | See "Size" below. | libghostty-vt is small, but the rest (renderer, fonts, input) would be ours. |
| Rendering and speed | Metal renderer, dirty-region drawing. Smooth with `ls -la`, colors and resizes in our checks. | Ghostty's renderer is excellent, but only reachable through the unstable embedding. |
| Unicode, true color | Grapheme clusters, wide characters, 256 colors and 24-bit color, Kitty keyboard and graphics protocols. Checked: `printf '\e[38;2;…m'` and `tput colors` (256). | Same or better in Ghostty itself. |
| IME and dead keys | `NSTextInputClient` with marked text. With `optionAsMetaKey = false` (SwiftTerm's default is `true`), ABC-AZERTY types `{` (⌥5), `|` (⌥⇧L) and `ê` (dead ^ then e), and US types `é` and `ü` with ⌥E and ⌥U. | Would be ours to write on top of libghostty-vt. |
| VoiceOver | None on macOS: SwiftTerm's `MacAccessibilityService` is empty. We add our own (below). | Ghostty's macOS accessibility lives in the Ghostty app, not in the library. |
| Light and dark themes | Native foreground, background, caret and selection colors take dynamic `NSColor`s, and SwiftTerm redraws on appearance changes. | Would be ours. |

libghostty would have meant writing the renderer, the input, IME and accessibility ourselves, against an API that is still moving. SwiftTerm gives all of that today, in Swift, under MIT.

We kept 1.99.6 rather than 1.18.0, the newest release without the build tool plugin, because 1.18.0 lacks fixes we need: a hidden terminal that did not redraw when shown again (#769), stale color replies that overwrote the host's colors (#778), key repeat, and marked text fixes.

## Size

In a Release build, SwiftTerm's object file holds about 3.1 MB of code and data for arm64 and 4.0 MB for x86_64, before the linker strips what is not used. The whole universal Release binary of the app is 69 MB, most of it from other packages. SwiftTerm also brings swift-argument-parser, swift-png and swift-png's dependency `h` into `Package.resolved` (its swift-docc-plugin dependency is not resolved for the app). None of them is linked on macOS: swift-argument-parser serves SwiftTerm's sample tool, and swift-png only its Linux, Windows, WASI and Android graphics.

## What we add on top of SwiftTerm

- **The process.** `TerminalProcess` (an actor in the core) opens the pseudo-terminal with `forkpty`, so the shell leads a session whose controlling terminal is the pseudo-terminal: job control, Control-C and hangup behave as in Terminal. `posix_spawn` cannot do this on macOS (it opens the terminal before the new session starts, and only bash takes the terminal by itself), so the child makes only async-signal-safe calls between the fork and the exec. Ending the terminal sends `SIGHUP` to the shell and the command in front, then `SIGKILL` to whatever is left in the shell's session after a grace period. A terminal closed while its shell is still being prepared never starts it.
- **Output.** `TerminalOutput` reads the pseudo-terminal only as fast as SwiftTerm parses: past 256 KB waiting, it stops reading, the pseudo-terminal fills up and the program that prints blocks, as in Terminal. `cat` of a huge file cannot fill the app's memory, and Control-C stops the screen at once. SwiftTerm parses off the main actor, through its `feedSender`, which it documents as safe from any thread; the main actor only draws.
- **Keys.** While a terminal has the keyboard, ⌘. sends Control-C to its command, as in Terminal, instead of interrupting the agent, and ⌘= makes the text bigger like ⌘+. Closing a terminal, or quitting, asks first when a command runs in it, in front or in the background (`npm run dev &`).
- **Find bar.** SwiftTerm's find bar has its words in English only; `AtelierFindBar` replaces it through `findBarProvider`, with its words in the String Catalog and its options (match case, regular expression, whole words) in the search field's menu, so that it fits a narrow docked terminal.
- **VoiceOver.** `AtelierTerminalView` is an accessibility text area named after its task ("Terminal of toto"), whose value is the visible screen. VoiceOver reads it; it does not follow the cursor line by line yet.
- **Colors.** The background is the design system's `bg-sunken` and the text `text-primary` (asset catalog colors `TerminalBackground` and `TerminalText`, light and dark). Selection uses the system's selected text color.

## Known limits

- **ANSI palette.** The design system has no tokens for the 16 ANSI colors, so the terminal keeps SwiftTerm's palette and asks for a minimum contrast of 4.5:1 against the background, which keeps every color readable in light and dark. To raise at step 9 (design pass): ANSI palette tokens in the design system.
- **Nerd Font glyphs.** Prompts that use Nerd Font icons (Starship, Powerlevel10k) show boxes: the terminal uses the system monospaced font, which has no Private Use Area glyphs. Ghostty embeds a fallback for them. A font setting, or a bundled symbols font, would fix it.
- **VoiceOver** reads the visible screen as one value; it does not announce new output as it arrives.

## Sources

- SwiftTerm: https://github.com/migueldeicaza/SwiftTerm
- libghostty-vt installation: https://lib.ghostty.org/vt/installing.html
- GhosttyKit packaged by the community: https://github.com/loeschg/GhosttyKit
- Embedding Ghostty in a macOS app: https://jwintz.gitlabpages.inria.fr/jwintz/blog/2026-03-14-kytos-terminal-on-ghostty/
- libghostty plans: https://x.com/mitchellh/status/2041275519535288629 and https://x.com/mitchellh/status/2072724957902381319
