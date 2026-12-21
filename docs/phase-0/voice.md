# Phase 0, spike 3: push-to-talk

What public APIs can do for a held voice shortcut, on-device speech recognition in French and English, and the routing of a transcript to a task. Checked in the Voice Lab (Window menu) on macOS 27.2, ad hoc signed, with the app in English and in French, light and dark. Nothing is sent to an agent: the panel ends on a confirmation that does nothing. No Accessibility API, no private API.

## What works

| Need | How | Result |
| --- | --- | --- |
| A global hold-to-talk shortcut | Carbon `RegisterEventHotKey` with an `InstallEventHandler` on the application target for `kEventHotKeyPressed` and `kEventHotKeyReleased`. | Press and release both arrive while another app is in front (Notes, five presses and five releases out of five). No Accessibility prompt. `eventHotKeyExistsErr` tells when another app holds the shortcut. |
| On-device recognition | `SpeechAnalyzer` with a `SpeechTranscriber` (`volatileResults`, optional `fastResults`), fed by an `AVAudioEngine` input tap converted to `bestAvailableAudioFormat`. | Works in French and English. Partial text shows while the key is held. |
| Task names the recognizer would not know | `AnalysisContext.contextualStrings[.general]`: each task name, alone and after the usual introducer ("sur toto", "on toto"). | Helps: with the phrases added, "Sur Toto, relance les tests" was heard right. With the bare names only, the same sentence came out as "Faire photo, relance tes tests". |
| Know whether the model is installed | `SpeechTranscriber.installedLocales`, then `AssetInventory.assetInstallationRequest(supporting:)`, which is `nil` when nothing is missing. | Reliable. See below for `AssetInventory.status(forModules:)`, which is not. |
| Install the French model | `assetInstallationRequest(supporting:)` then `downloadAndInstall()`, its `Progress` polled for the bar. | 19 seconds. It installs fr-FR, fr-CA, fr-CH and fr-BE together. English (en-US) was already installed. No `AssetInventory.reserve(locale:)` was needed: reserved locales stayed empty and recognition worked. |
| Permissions | `AVAudioApplication.requestRecordPermission()` at the first press, with `NSMicrophoneUsageDescription` (English and French in `InfoPlist.xcstrings`). The hardened runtime needs the `com.apple.security.device.audio-input` entitlement. | One system prompt, for the microphone. `SpeechAnalyzer` asks for no speech recognition authorization: the app has no `NSSpeechRecognitionUsageDescription`, and a command-line probe transcribed with `SFSpeechRecognizer` status "not determined". |
| Routing | `VoiceCommandParser` in the core, pure, with Swift Testing tests. | "Sur Toto, relance les tests" gives task `toto`, instruction "relance les tests". An unknown or misheard name gives "No Task Understood" with the heard text. |
| Feedback and confirmation | A borderless, non-activating `NSPanel` subclass that can become key, `.statusBar` level, `.canJoinAllSpaces` and `.fullScreenAuxiliary`. | Listening (level meter, timer, partial text), then the task and the instruction with Confirm (Return) and Cancel (Escape), or the reason nothing was understood. Matches the prototype. Checked in light and dark, in English and French. |

## Verdict

- **The gesture works.** A global shortcut held from any app, press and release, without the Accessibility permission.
- **Apple's recognizer is not good enough for commands that mix French and English jargon.** It turns English words of the trade into French ones ("README" as "redythmi", "pull request" as "poule request", "push" as "pousse", "main" as "Maine") and mishears English task names ("billing-api" as "being a AI"). Giving these words as contextual strings changed almost nothing. Plain French comes out well.
- **Parakeet is the best of the three on the same recordings, and the fastest.** Parakeet Ultra (a post-training of NVIDIA's Parakeet TDT 0.6B v3) run by FluidAudio, with the task names and the jargon as custom vocabulary, found the right task in 6 sentences out of 7 and a right instruction in 6, and it is the only engine that heard "README". It transcribes a sentence in about 60 ms on the Neural Engine. Whisper large-v3-turbo with a prompt found 7 tasks out of 7 but missed "README" and takes about ten times longer. Apple found 4 tasks and 1 or 2 usable instructions.
- **Recommendation for the gate:** use FluidAudio with Parakeet Ultra and the task names plus a jargon list as custom vocabulary. FluidAudio is a Swift package (Apache 2.0, Core ML, macOS 14+); the model is a 615 MB download from Hugging Face. It is a third-party dependency, justified because no Apple API reaches this quality on mixed French and English. The gesture, the panel and the parser do not depend on the recognizer, so the lab's `SpeechAnalyzer` code can be swapped without touching them.

## Three recognizers on the same recordings

Seven sentences said by the user into the Mac's built-in microphone, recorded by the Voice Lab ("Keep Recordings"), then transcribed by each engine on an M2 Max:

- **Apple**: `SpeechAnalyzer` in the app, with the task names and jargon as contextual strings.
- **Whisper**: whisper.cpp 1.9.6, `ggml-large-v3-turbo-q5_0` (575 MB, Metal), with the same words as `--prompt`.
- **Parakeet**: FluidAudio (main branch, 20 December 2026), Parakeet Ultra (615 MB, Neural Engine), with the same words as custom vocabulary (`AsrManager.setCustomVocabulary`) and the language given.

The route is what `VoiceCommandParser` makes of each text, with the tasks toto, atelier, atelier-core, billing-api and docs. ✓ means the right task and an instruction an agent would read correctly.

| Said | Apple | Whisper with prompt | Parakeet Ultra with vocabulary |
| --- | --- | --- | --- |
| sur docs, mets à jour le README | "Sur doc met à jour le redythmi." → docs, wrong word | "Sur doc, met un jour l'heure et demie." → docs, wrong instruction | "Sur Doc met à jour le readme." ✓ |
| sur billing-api, ouvre une pull request | "Sur bidding API ouvre une poule request." → billing-api, "poule request" | "Sur billing-api, ouvre une pull request." ✓ | "Sur Building API, ouvre une pull request." ✓ |
| sur toto, merge la branche et lance le build | "Sur Toto, M, la branche et lance le build." → toto, "M," | "Sur toto, merge la branche et lance le build." ✓ | "Sur Toto merge la branche et lance le build." ✓ |
| sur atelier-core, relance les tests et corrige le lint | "Sur atelier corps relance…" → ambiguous | "Sur atelier-core, relance les tests et corrige le lint." ✓ | "Sur Atelier Core relance les tests et corrige le lint." ✓ |
| sur toto, push le commit sur main | "Sur Toto, pousse le commit sur Maine." → toto, "pousse… Maine" | "Sur toto, push le commit sur main." ✓ | "Sur Toto, push le commit sur Maine. Toto" → toto, "Maine" and a stray word |
| on toto, rerun the tests | "Untoto, rerun the test." → no task | "On toto rerun the test." ✓ | "An toto re-run the test." → no task |
| on billing-api, open a pull request and ask for a review | "On being a AI, open a full request…" → no task | "On billing API, open a pull request…" ✓ | "On building a PI, open a pull request…" ✓ |

- **Speed after the release**: Apple about 100 ms, Parakeet 45 to 70 ms per sentence with the model loaded, Whisper 620 to 740 ms per sentence from the command line (model load included; in memory it would be less, not measured).
- **Without hints**: Whisper found 4 tasks, Parakeet v3 and Parakeet Ultra 5 each, but the instructions were already right with Parakeet ("pull request", "merge", "push", "readmi"). The vocabulary fixed "README" for Parakeet and the task names for Whisper. With Parakeet v3, the vocabulary made one name worse ("billing-api" heard as "building"), so the vocabulary needs tuning per model.
- **Weak spots of every engine**: the introducer said quickly before a short name ("on toto" heard as "un toto", "an toto", "Untoto"), and short invented names. Parakeet once added a stray word at the end ("Toto").
- The first version of the parser sent "atelier corps" to the task `atelier`, because an exact name won over a longer approximate one. An exact name now wins only when no other name reaches further into the sentence: "atelier corps" is ambiguous between `atelier` and `atelier-core`.

## Latency

Measured live with the user's voice, French, `fastResults` on:

- **Release to final text: 87 to 120 ms** (about fifteen attempts). The final text is ready before the panel has finished resizing.
- **Press to recording: under 100 ms, or about 3.1 s with a Bluetooth headset.** With Pixel Buds as the input, three presses out of four took 3.1 to 4 s to start recording. The fourth started at once because the headset was still in its call profile from the press before. macOS switches a Bluetooth headset to its call profile (narrow band, lower quality) when its microphone opens, and that switch takes seconds. Whatever the user says in that time is lost, and it is the start of the sentence: the task name.
- **Recording the Mac's own microphone removes the switch.** The lab sets the input of its `AVAudioEngine` to the built-in microphone (Core Audio, `auAudioUnit.setDeviceID`), whatever the system input is. The headset stays in its music profile and recording starts within the second of the press. The first two presses after a relaunch still took 6 to 7 s, while the headset was the system input; the cause was not found.
- From audio files with synthetic voices (command-line probe): 90 to 250 ms for a whole file, model load included.

## French quality

- Plain French comes out well: "relance les tests", "met à jour le", "la branche et lance le build".
- English jargon inside a French sentence fails, with the vocabulary given or not: "README" as "redmi" or "Rythmi", "pull request" as "pest", "merge" as "Mer", "docs" as "Duck" or "doc".
- The introducer and the name can merge into one word: "Surduck", "Sdoc". The parser then finds no introducer.
- Short invented task names are a weak point. "toto" became "photo" twice and "Toto" twice. "atelier" became "earlier" in an English sentence. "pull request" became "bull roquette" and "call request". The contextual strings help with names, not with jargon.
- A sentence whose start falls in the Bluetooth switch loses its introducer and task ("Photo, Roland test").
- The probe once returned only the end of a sentence ("pour la facture."). That was with synthetic voices and was not seen live.

## What does not work, or needs care

- **⌥Space has a cost.** While Atelier holds it, ⌥Space no longer types a non-breaking space in any app (French typists use it before ":" and "?"). Alfred and some launchers use it by default, and then registration fails with `eventHotKeyExistsErr`. ⌃⌥Space selects the next input source when that macOS shortcut is on, and ⌥⌘Space opens a Finder search. The lab offers four shortcuts and shows the known conflict of each (⇧⌥Space has none known). The product needs the shortcut to be a setting from day one.
- **The first press is eaten by the prompt.** The microphone prompt takes the key's release, so the first press after install records nothing. The panel says nothing was heard.
- **Denial is final until System Settings.** After "Don't Allow", the app can only point to Privacy & Security › Microphone (the panel has a button for it). Turning the switch on there makes macOS offer "Quit and Reopen". Allowing from the prompt itself needs no relaunch.
- **"Quit and Reopen" relaunches whichever copy LaunchServices prefers.** With several builds of the app on disk (one per worktree), macOS relaunched the copy from another worktree, which had no Voice Lab. This only affects development. The voice settings are saved, so the right copy comes back with its shortcut registered.
- **Ad hoc signing re-asks the microphone after every build**, because the permission is tied to the code signature. Signing with a development certificate (`Local.xcconfig`) avoids it.
- **`AssetInventory.status(forModules:)` is wrong.** It answers "supported" (not installed) even for en-US, which is installed and works. The lab reads `installedLocales` and the installation request instead.
- **`AVAudioNode.installTap` is deprecated in macOS 27.** There is no warning while the deployment target is macOS 26. The tap block must not inherit the main actor, so the capture lives in a `nonisolated` class.

## Parakeet in the Voice Lab

The lab has an Engine picker: Apple Speech or Parakeet. Parakeet comes from FluidAudio 0.18.7, added to the app as a Swift package (pinned in `Package.resolved`).

- The model (Parakeet Ultra, 615 MB) is downloaded from the lab with `AsrModels.download(version: .ultra)` and a progress bar. It lands in FluidAudio's cache, `~/Library/Application Support/FluidAudio/Models`.
- Loading it takes about 12 s the first time, while Core ML compiles it for the Neural Engine. The lab loads it when Parakeet is chosen and at launch, not at the first press.
- While the key is held, the lab records 16 kHz audio and transcribes what it has every half second for the partial text. At the release it transcribes the whole recording, with the task names and the vocabulary as custom vocabulary.
- `AnalyzerInput(buffer:)` traps on 16 kHz Float32 buffers, so the capture now wraps the audio for each engine instead of always for `SpeechAnalyzer`.

## The parser

`VoiceCommandParser` (core, `Voice/`) takes the transcript and the list of task names:

- It skips fillers ("ok", "euh", "alors", "um"), then needs an introducer: "sur", "pour", "dans", "à" in French, "on", "for", "in" in English. Without one it says no task was mentioned instead of guessing.
- It compares each task name with the next spoken words, folded (case, accents, width) and joined, so "atelier core" matches `atelier-core`. It allows one error for names of 4 to 7 letters, two from 8, none below 4.
- An exact match wins, and the longest exact match wins over a shorter one. Two approximate matches, or an approximate one close to another name, give "ambiguous" with the candidates.
- The instruction is the rest of the original text, without the separator after the name and without a final period. A name with nothing after it gives "no instruction".

## Consequences for the product

- The gesture holds: global press and release work without the Accessibility permission. Ship it with a configurable shortcut and a clear message when it is taken.
- Record the Mac's built-in microphone by default, even when a Bluetooth headset is the system input: no three-second switch, better audio, and the headset keeps playing in good quality. Offer the system input as a choice for Macs without a built-in microphone. Keeping the microphone open between presses would also avoid the switch but shows the recording indicator all the time: not acceptable.
- Show the listening panel at once, and show when the microphone is really recording (the level meter moves).
- Let the user read and fix the instruction before it is sent: the panel should make the text editable, not only Confirm or Cancel.
- Feed the task names to the recognizer as "sur <name>" and "on <name>", and refresh them when tasks change.
- Encourage task names that are real words or that the recognizer knows. Short invented names will be misheard.
- Download the model the first time voice is turned on, from a screen that says why and how big. Nothing else needs the network.
- Keep the confirmation step: a misheard name gives "No Task Understood" today, but a misheard name that happens to be another task would route to the wrong one.

## Not tested

- Parakeet live in the app: it builds and loads, but no attempt was spoken with it before the PR. The comparison above was made on recordings.
- The Parakeet download from the app (the model was already in the cache from the comparison).
- The shortcut from another Space and over another app's full screen. Carbon hot keys are not tied to a Space, and the panel uses the flags checked in spike 2, but this was not done by hand.
- A custom language model (`DictationTranscriber` with `SFSpeechLanguageModel`).
- Parakeet or Whisper inside the app: memory use, model loading time at the first press, partial text while the key is held (FluidAudio has a sliding-window streaming mode).
- More speakers and more sentences: seven sentences from one speaker rank the engines, they do not measure them.
- Why the first presses after a relaunch took 6 to 7 s with the built-in microphone while the headset was the system input.
- English live with the user's voice (only the probe, with synthetic voices).
- Whether `fastResults` changes latency: every live attempt had it on.
- That no audio or text leaves the Mac. The API is on device and the app opens no connection, but network traffic during recognition was not watched.
- A noisy room, an accent other than the user's, long sentences.
- Whether focus goes back to the frontmost app after the panel closes.
