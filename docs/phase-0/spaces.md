# Phase 0, spike 2: macOS Spaces

What public AppKit APIs can and cannot do with Spaces, checked by hand in the Spaces Lab (Window menu) on macOS 27.2, in light and dark. No private CGS or SkyLight API, no Accessibility API.

## What works

| Need | How | Result |
| --- | --- | --- |
| Detach a pane into its own window and re-attach it | One `NSWindow` per widget, `WidgetBoard` in the core keeps docked and detached widgets. Closing a widget window docks it again. | Works, from the lab and from the Attach button in the widget's title bar. |
| Know where a widget window is | `isOnActiveSpace`, `isVisible`, `isMiniaturized`, `collectionBehavior`, turned into `SpacePresence` in the core. Refreshed on `NSWorkspace.activeSpaceDidChangeNotification`, occlusion and key changes. | Works. A window moved to another Space reads "On Another Space", and every Space change is seen. |
| Activating a widget switches to its Space | `NSApp.activate()` then `makeKeyAndOrderFront(nil)`. | Works, also from the non-activating attention panel while another app is active, and from another app's full-screen Space. |
| Bring a widget to the current Space | Insert `.canJoinAllSpaces`, wait about 250 ms, remove it, then order front. | Works, without a Space switch. Removing the flag at once leaves the window where it was, and `.moveToActiveSpace` makes macOS switch Space instead. This is a workaround. |
| A panel on every Space | `NSPanel`, `.nonactivatingPanel`, `.floating`, `hidesOnDeactivate = false`, `.canJoinAllSpaces`. | Works on every desktop Space. |
| Frames survive quit and relaunch | `setFrameAutosaveName` per widget, the board saved in `UserDefaults`, detached widgets reopened at launch. | Works after a normal Quit. |
| Windows restored by macOS | `isRestorable`, a `restorationClass`, `applicationSupportsSecureRestorableState`. | macOS calls the restoration class after Quit and Keep Windows (⌥⌘Q) and frames come back. It should do the same when the user turns off "Close windows when quitting an application" (not tested). |

## What does not work

- **The Space of a window is not restored.** With windows spread over two Spaces, restoration (tested twice with ⌥⌘Q) and the app's own reopening both put every window on the active Space. No public API reads a Space id or sends a window to a given Space.
- **By default macOS restores nothing.** "Close windows when quitting an application" is on by default, so after a normal Quit the app must reopen its widgets itself. It does, from the saved board and frames.
- **The panel shows over other apps' full-screen Spaces.** `.canJoinAllSpaces` alone puts the panel over a full-screen app, with `.fullScreenNone` and without `.canJoinAllApplications`. `.fullScreenAuxiliary` changes nothing either.
- **No API says whether the active Space is full screen.** The lab uses a heuristic: a layer 0 window of another process covers a whole display (`CGWindowListCopyWindowInfo`, which needs no permission for layer, bounds and owner). It hides the panel there and shows it again elsewhere. It can be fooled by a borderless window that fills a display while the menu bar is hidden. The window server needs a moment after the Space change, so the check runs twice, 300 ms apart.
- **Create, name or list Spaces, move a window to a chosen Space, or follow a user's drag between Spaces as it happens.** None has a public API. The app only sees the result, at the next Space change or occlusion change.

## Consequences for the product

- A widget remembers its frame per task, not its Space. After a relaunch, widgets come back on the active Space. The user can move them again with Mission Control.
- "Show" on a widget (from the attention queue or by voice) is the reliable way to reach it: macOS switches to its Space.
- "Bring Here" uses a timing workaround. Keep it behind one function so it can be removed if macOS gets a public API.
- The attention queue must hide itself over another app's full screen with the heuristic, because the window flags do not do it.
- A "workspace" stays a separate concept in the model: the app cannot address a macOS Space, so a workspace cannot be a Space id.

## Not tested

- Restoration at logout and login.
- A window dragged between Spaces in Mission Control while the lab watches (the moves were made with Bring Here and the all-Spaces toggle; what the app observes is the same).
- Several displays with "Displays have separate Spaces" on or off.
- Stage Manager.
