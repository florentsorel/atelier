# Atelier

Atelier is a native macOS app for people who work with coding agents. Each task (a project, a branch, its agent sessions) owns a set of widgets: agent conversation, terminal, web preview, diff. The goal is to run several agents in parallel without losing track of which one needs you.

Status: phase 0 is done. Phase 1 is done (steps 1 to 5). Phase 2 has started: step 6, the terminal widget, is done (described at the end of this paragraph). Step 1 is the core model and its storage (`Packages/AtelierCore`: `AtelierTask`, `TaskState`, `TaskStateMachine`, `AttentionQueue`, the event journal and `TaskStore` on SQLite). Step 2 is the main window: the task list grouped by state, the New Task sheet, a Git worktree per task under the app's data folder, the agent widget (conversation, permissions, Interrupt and Stop) and the Task menu. Step 3 is the attention queue everywhere: a floating panel on every Space that answers permissions next to the exact command, a menu bar item with the count of waiting tasks, and global shortcuts to reach a task (⌃⇥, ⌃⌥1 to ⌃⌥9, ⌃⌥O, ⌃⌥N), each also in the Go menu. Step 4 is detached agent widgets: a task's agent moves into a window of its own and back (Widget menu, toolbar, title bar button), the task's widget board in the store keeps its placement and frame, detached widgets reopen at launch on the active Space, and going to a task brings its detached widget forward. Step 5 is first launch and Settings: a two-step setup (project folders, then the agents found in the login shell's PATH with their install and sign-in state and the default agent) that can be skipped and reopened from Settings, and a Settings window with General, Agents and Shortcuts, where every shortcut is listed and can be changed. Step 6 is the terminal widget: each task can have a terminal, a login shell in its worktree with the user's login environment, docked next to the agent or detached in a window of its own like the agent, reopened at launch; the Terminal menu shows it (⌃⌘T), clears it, finds in it and changes its text size, and the Widget menu detaches and attaches it; archiving the task or quitting the app ends the shell and what it runs, and closing a terminal or quitting while a command runs in front of a shell asks first (`docs/phase-2/terminal.md`). Phase 0 left three spikes, each with a window in the Window menu: the Session Lab drives a Claude Code session, the Spaces Lab detaches widgets and shows what public APIs can do with Spaces (`docs/phase-0/spaces.md`), and the Voice Lab checks a held global shortcut, on-device recognition in French and English, and the routing of a transcript to a task (`docs/phase-0/voice.md`).

## Product direction

**Now: a standalone app.**

- A main window with the task list and the agent conversation. Panes (preview, terminal, diff) start docked in it.
- Any pane can be detached into its own real macOS window (a widget) and moved to another Space. It can be re-attached.
- An attention queue, visible on every Space, lists the tasks waiting for the user: permissions first, then questions, then reviews, oldest first.
- Push-to-talk voice commands route an instruction to a task ("on toto, rerun the tests").
- Nothing else to install: no AeroSpace, no Accessibility permission.

**Later, only if the app proves itself in daily use: a tiling window manager.**

The long-term idea is a tiling WM built around agent work, for people who run agents all day: every task gets a workspace, windows tile themselves, the attention queue drives focus. It could be our own WM or a layer on top of AeroSpace. This is decided at the last gate of the roadmap, not before.

What this means for the code today:

- Do not build the WM. Do not use the Accessibility API or private window-server APIs.
- Keep it possible. Layout logic (a tree of tiles turned into frames) lives in its own module, as pure functions with no dependency on widget content or on `NSWindow`. Today it arranges our own widgets on one Space. Later the same code could arrange windows we do not own.
- Keep "task", "widget" and "workspace" as separate concepts in the model, even while a workspace is just a macOS Space.

## References

- Plan (scope, roadmap, gates, technical choices, risks): https://claude.ai/artifact/KpZjhS6swpwasrHyEHRhe9
- UI prototype (8 screens): https://claude.ai/artifact/WytNKg7mhpBm1dbEqth4EX
- Design system "Atelier" (tokens, usage rules): https://claude.ai/artifact/NihBNVRXaerKBZVHfoAMtv

The plan wins over this file on scope. The design system wins on appearance. If code and design system disagree on a value, fix the code or raise it, do not invent a third value.

## Stack

Planned choices. Phase 0 exists to confirm the ones marked "to confirm".

- Swift 6, Xcode project, macOS 26 or later.
- SwiftUI for the content of windows. AppKit for the windows themselves: one `NSWindow` per widget, `NSPanel` for what floats (attention queue, voice panel).
- Spaces: public AppKit only. Activating a window switches to its Space. The attention panel uses `.canJoinAllSpaces` and hides itself while another app is in full screen, because the collection behavior flags do not keep it out.
- Agent sessions: the app launches Claude Code itself (`claude --print --input-format stream-json --output-format stream-json --verbose --permission-prompt-tool stdio`) and talks to it over that JSON stream. Permission requests arrive on the stream as `can_use_tool` control requests and are answered there. The `post_turn_summary` event tells a question to the user (`blocked`) from finished work (`review_ready`). Hooks are a complement, not the main signal. The app reads the user's login shell environment once (`-l -i -c`, stdin closed, with a timeout) and shares it between agent detection and agent launch, so both find the same commands. Detection runs `--version` and, for Claude Code, `claude auth status --json`; the app never runs an agent's login for the user, it says which command to run. Gemini CLI is detected but not driven in version 1.
- Core: tasks, states, attention queue, event journal. Local storage in SQLite through the system `SQLite3` module, with no wrapper library. The schema version is `PRAGMA user_version`; each version adds a migration and never edits an older one. The file uses WAL and a 5 s busy timeout, because the `atelier` CLI and the MCP server will open it too. Failed tasks are in the attention queue, after reviews.
- Terminal: SwiftTerm, pinned to an exact version (`docs/phase-2/terminal.md` says why not libghostty). SwiftTerm parses and draws; the core's `TerminalProcess` actor owns the pseudo-terminal and the shell. It starts the shell with `forkpty`, because `posix_spawn` cannot give it a controlling terminal on macOS. SwiftTerm's build tool plugin needs `-skipPackagePluginValidation` for `xcodebuild` (and "Trust & Enable" once in Xcode); `-onlyUsePackageVersionsFromResolvedFile` goes with it, so that only the reviewed revision in `Package.resolved` runs. `optionAsMetaKey` stays off, so that ⌥ types `{`, `|` and `~` on AZERTY. SwiftTerm has no VoiceOver support on macOS: `AtelierTerminalView` adds it. Web preview: `WKWebView`.
- Global shortcuts: Carbon `RegisterEventHotKey` (press and release, no Accessibility permission). The app's shortcuts are registered exclusively: only an exclusive registration learns that another app holds the keys, and the app then lists them in the Go menu, the menu bar item and the attention panel. While Atelier runs, its keys no longer reach other apps: ⌃⇥ stops switching tabs in browsers and terminals. The task shortcuts use ⌃⌥ (⌃⌥1 to ⌃⌥9, ⌃⌥O, ⌃⌥N) and not the plan's ⌥ alone, because ⌥ with a digit or a letter types a character on many layouts: `{` is ⌥5 on French AZERTY, German puts brackets on ⌥5 to ⌥9, ⌥N is the `~` dead key, and an exclusive registration would take those characters away in every app. Every shortcut has its default keys in the core (`ShortcutAction.defaultKeys`, `ShortcutSlot.defaultTaskModifiers`); the user changes them in Settings › Shortcuts, which stores only the changes. The rules live in the core `ShortcutRules`: a key needs a modifier; ⌥ or ⇧ alone with a character key is refused because it types a character (⌥Space is the one exception, kept for push-to-talk); one modifier with an arrow, Delete, Return (except ⌘↩), Home, End or Page Up/Down, or ⇧ with ⌘ or ⌥ and one of those keys, is text editing and refused; keys macOS or the standard menus use are refused; a global shortcut holds two of ⌃⌥⌘, or ⇧ with ⌃ or ⌘, because it takes its keys from every app (Tab, Space and F-keys need one modifier, as in ⌃⇥ and ⌥Space); Allow Permission takes ⌘ with another modifier and never Return, Space or Tab; and two of our shortcuts cannot share keys, also when one is given its default back. A global shortcut fires on the key's place, so its label is what that key types on the layout selected now. A saved shortcut that breaks the rules acts with its default keys, or none if those are taken, and Settings shows its problem. Global shortcuts re-register as soon as their keys change, and are let go while the user records new keys.
- Voice: the hold-to-talk gesture, the panel and the parser are confirmed. The recognizer is not settled: `SpeechAnalyzer` mishears English jargon and task names inside French, while Parakeet Ultra run by FluidAudio (a Swift package, Core ML), with the task names as custom vocabulary, did best and fastest on the same recordings, ahead of Whisper (`docs/phase-0/voice.md`). The Voice Lab already offers Parakeet through FluidAudio (Swift package, pinned) next to Apple Speech; the product's choice is made at the phase 0 gate. Record the Mac's built-in microphone: a Bluetooth headset's microphone takes seconds to open.
- For agents: a `atelier` CLI and a local MCP server.

Add a third-party dependency only when writing it ourselves is clearly worse, and say why in the PR.

## Build

- Open `Atelier.xcodeproj` in Xcode and run the `Atelier` scheme.
- From the command line: `xcodebuild -project Atelier.xcodeproj -scheme Atelier -configuration Debug -derivedDataPath build -skipPackagePluginValidation -onlyUsePackageVersionsFromResolvedFile build`. The app lands in `build/Build/Products/Debug/Atelier.app`.
- `Atelier/` is a file-system synchronized group. A file added to that folder is part of the app target. Do not edit `project.pbxproj` to add sources.
- Inside `Atelier/`, folders follow features (`App/`, `MainWindow/`), not file kinds.
- Signing is ad hoc by default (`Atelier.xcconfig`). To sign with a development certificate, copy `Local.xcconfig.example` to `Local.xcconfig`.
- The app target uses MainActor default isolation and Approachable Concurrency, like Xcode's app template. A `nonisolated async` function therefore runs on its caller's actor. Work that must leave the main actor is marked `@concurrent` or lives in an actor.
- The core lives in the local Swift package `Packages/AtelierCore`, linked by the app. It has no UI import. Its tests use Swift Testing: `swift test --package-path Packages/AtelierCore`.
- CI (`.github/workflows/ci.yml`) runs the core tests and builds the app on every pull request and on `main`. It pins the Xcode version of the `xcode-27` runner image; when you move to a newer Xcode, update the workflow in the same change.

## Swift

- Swift 6 language mode with complete concurrency checking. No `@unchecked Sendable` or `nonisolated(unsafe)` without a comment that explains why it is safe.
- UI state is `@MainActor`. Session and process state live in actors. Use async/await and structured concurrency. No completion handlers or `DispatchQueue` in new code. Long-running work honors cancellation.
- Observation (`@Observable`), not `ObservableObject`.
- No force unwrap, `try!` or `as!` outside tests. Errors are typed and carry what the user needs to act.
- The core (tasks, states, queue ordering, layout) builds and tests without any UI import.
- Tests use Swift Testing. A state machine or an ordering rule gets a test before it gets a screen.
- Log with `os.Logger`, one category per subsystem. No `print`.
- One main type per file. Prefer small value types to class hierarchies.

## Language

Everything in this repo is written in English: code, identifiers, comments, docs, commit messages, PR titles and descriptions, and the default UI strings.

## Comments

Code should read without comments. Write one only in two cases:

- **Domain knowledge.** A business rule that the code cannot express by itself, for example why permissions come before questions in the attention queue.
- **A hack or a workaround.** What it works around, why the obvious way does not work, and when it can be removed.

Never write a comment that narrates the work or the conversation that led to the code: no "as discussed", "changed to X as requested", "new approach", "fixed the bug where". That history belongs in the commit message, not in the source. A comment describes the code as it is, not how it got there.

## macOS app

- It must feel like a Mac app: standard window chrome and traffic lights, system font, SF Symbols, standard controls before custom ones.
- Follow the design system. Standard controls keep the system accent color: no `tint`, no fixed color on them, and no `AccentColor` in the asset catalog. The rest of the chrome is neutral. Every other color is reserved for agent states, and a state is always a shape, a word and a color, never color alone.
- The app has a light theme and a dark theme, and both are first-class. It follows the system appearance. Every screen is designed, built and checked in both. Colors come from semantic system colors or from asset catalog colors with a light and a dark variant, never from a fixed value in code.
- Support Increase Contrast and Reduce Motion. Every control has an accessibility label and is reachable from the keyboard.
- Every action exists as a menu item. Shortcuts are listed in one place and can be changed in Settings.
- The Task and Widget menus act on the task of the detached widget the user is in, else on the task selected in the main window.
- Windows remember their frame per task. Quitting and relaunching reopens detached widgets with their frame, on the active Space: no public API restores a window's Space (`docs/phase-0/spaces.md`).
- Ask for a permission only at the moment it is needed, with the reason. Version 1 needs the microphone, nothing else: `SpeechAnalyzer` asks for no speech recognition authorization.
- Strings go through a String Catalog. English is the default language, French is provided.
- The app keeps its data in `~/Library/Application Support/local.atelier.Atelier` (`Atelier.sqlite`, and `Worktrees/` for the task worktrees). To try the app without touching that data, launch it with `-AtelierDataFolder <folder>`. That folder does not hold the user defaults: to try the app with settings of its own, build a copy with another bundle id (`PRODUCT_BUNDLE_IDENTIFIER=local.atelier.Atelier.<name>`), one no other copy uses. Settings (project folders, default agent, shortcuts, whether the setup was done) live in the app's user defaults under `Settings.*`, through `AppSettings`; the app is not sandboxed, so project folders are plain paths, not security-scoped bookmarks.
- Keyboard shortcuts are listed in `ShortcutAction` in the core, and `Atelier/App/AppShortcuts.swift` reads the user's keys for them. Menu items and buttons take their shortcut from there; only the default and cancel actions of a dialog use `.defaultAction` and `.cancelAction` directly.
- No em dashes in UI copy, comments or docs.

## Safety rules of the product

- Voice never validates a risky action on its own. A permission request, a push or a deletion is confirmed on screen.
- An agent's permission request is shown with the exact command it wants to run.
- The app never sends code or transcripts anywhere except to the agent the user launched.

## Working in this repo

- Agent skills in `.agents/skills` give general Swift and macOS guidance. Where a skill and this file disagree, this file wins.
- Every feature goes through a pull request on GitHub (`origin`): a branch from `main`, then a PR into `main`. Do not commit features directly on `main`.
- Ask before committing and before pushing. Each one is approved separately.
- Build and run the tests before saying something works, and say what was not verified.
- Respect the roadmap gates. Do not start work that belongs to a later phase because it looks easy.
- When a decision here turns out wrong, change this file in the same change as the code.
