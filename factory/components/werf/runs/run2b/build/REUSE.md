# Reuse

## Packages

| Package | Version | Last release | Licence | Reason |
|---|---|---|---|---|
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) (Apple) | 1.8.2, exact | 4 June 2026 | Apache 2.0, fits with publishing under MIT | Commands, options and `--help` of `werfcore-test`. Named in build.yaml. Used by the test program only. |

Run 2 adds no package. The app, `WerfCore` and `WerfSystem` use none. Tag 1.7.2 is of a later date (8 July 2026) but of an older line, so 1.8.2 was taken.

## Per capability

| Capability | Reused | Why, or why built |
|---|---|---|
| Rename without replacing | `renamex_np` with `RENAME_EXCL` | The only call of macOS that never replaces, in one step |
| Copy on one disk | `clonefile` | Costs no space and no time, and is whole or not there |
| Copy to another disk | `read` and `write`, then `fcopyfile` for dates, tags and rights | `copyfile` with callbacks could not stop at an exact byte, which FD3 needs |
| Flush | `F_BARRIERFSYNC` for the journal, `F_FULLFSYNC` for a copy before its original goes | macOS gives the order and the safety |
| Work with other programs | `NSFileCoordinator` | NAT-06; sync programs and editors take part |
| Lock between processes | `flock` | Goes by itself when a process dies |
| JSON | `Codable`, `JSONEncoder` | In Foundation |
| Queue and state | Swift actors, `Mutex` | In the language; checked by the compiler |
| Log | `os.Logger` | Codes only, never a name |
| Lists, tabs and places | AppKit views, drawn by Werf | AD-02. One view for rows, ghost files and both strengths |
| Panels, settings, status line | SwiftUI | AD-02 |
| Finding files | `MDQuery` of Spotlight | D7: no index of Werf's own |
| File events | `FSEvents` | One stream for all open folders and what is in them |
| Preview | `QLPreviewPanel`; `NSTextView` with the plain text of pages, mails and SVG | US-2/AC16: Quick Look could load parts from the internet |
| Drag, paste and files that an application promises | `NSDraggingSession`, `NSFilePromiseReceiver`, `NSPasteboard` | The only way that works with every application |
| Share, open, show in Finder, eject | `NSSharingServicePicker`, `NSWorkspace` | Part of macOS |
| Notifications | `UserNotifications` | Part of macOS |
| Online only files | the file flags of macOS and `NSFileManager` for the download | Works for every drive that its app keeps through macOS |
| Merge of data files from two Macs | built | By entry and by time; the format is Werf's own |
| Driving the app in tests | built, `werf-drive` and the stage | XCUITest needs an Xcode project, which build.yaml excludes |
| Tests | Swift Testing, `hdiutil`, `sandbox-exec` | Come with Xcode and macOS |
| Journal and recovery | built | No framework undoes or finishes a file change after a crash. The table of 6.2 is specific to Werf |
| Undo | built | `UndoManager` holds closures. Werf needs a plan that is checked and journaled again |
| File system in memory | built | Needed for the contract suite and for the rehearsal |
| Mutation test | built, one script | No maintained tool for Swift 6.4 was looked for; the script is about 100 lines |
