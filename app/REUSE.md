# Reuse

## Packages

| Package | Version | Last release | Licence | Reason |
|---|---|---|---|---|
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) (Apple) | 1.8.2, exact | 4 June 2026 | Apache 2.0, fits with publishing under MIT | Commands, options and `--help` of `werfcore-test`. Named in build.yaml. Used by the test program only. |
| [SwiftTerm](https://github.com/migueldeicaza/SwiftTerm) | 1.21.0, exact | 1 December 2026 | MIT | The terminal in the lower area (ADR-002). Its sources stand in `Vendor/SwiftTermView`, without the one Metal shader, for that needs a tool that Xcode does not have at first and Werf does not draw with it. `Tests/tools/check-vendor.sh` compares them with the package. |
| [MCP Swift SDK](https://github.com/modelcontextprotocol/swift-sdk) | 1.0.0, exact | 16 December 2026 | Apache 2.0, older parts MIT | The server in WerfLink that Claude Code talks to (AD-14). Since run 6 the app is also the client that talks to plugins with it (ARCHITECTURE 5.10). |
| [swift-markdown](https://github.com/swiftlang/swift-markdown) (Apple) | 0.9.0, exact | 21 September 2026 | Apache 2.0 | Reads Markdown for the preview (AD-14). It only reads: Werf draws the page itself, so nothing in the text can load a file. Brings swift-cmark 0.9.0. |
| [HighlightSwift](https://github.com/appstefan/HighlightSwift) | 1.2.0, exact | 20 November 2026 | MIT, with highlight.js under BSD 3 | Finds keywords, texts and comments of code (AD-14). Runs highlight.js in JavaScriptCore of macOS, without a network or a web page. |
| [ZIPFoundation](https://github.com/weichsel/ZIPFoundation) | 0.9.21, exact | 21 November 2026 | MIT | Packs and unpacks (AD-14, 6.8). It stands behind one file of Werf, `ZipFiles`, that reads the directory of a zip first, for the package leaves out protected items without a word. |

The SDK brings packages that Werf does not name itself. All are pinned in `Package.resolved`: swift-nio 2.106.1, swift-crypto 5.4.0, swift-collections 1.7.8, swift-atomics 1.3.1, swift-asn1 1.8.1, swift-log 1.18.0, swift-system 1.9.1 (Apache 2.0) and Yams 6.4.1 (MIT). It uses them for its network transports, which neither WerfLink nor the app starts: both speak over stdin and stdout.

`WerfCore` uses no package. `WerfSystem` uses ZIPFoundation and, since run 6, the MCP Swift SDK. The plugins in `plugins/` use no package at all, only macOS. Tag 1.7.2 is of a later date (8 July 2026) but of an older line, so 1.8.2 was taken.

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
| Shells in a tab | `openpty` and `posix_spawn` | A child gets its own terminal, and nothing of Werf's open files |
| Following the folder in zsh | built, a small `.zshenv` of Werf's own | zsh tells its folder and prompt over a channel of its own. The user's files are read as always and are not changed |
| Connection between Claude Code and Werf | a Unix socket, `flock`, the plugin system of Claude Code | No network port (AD-08) |
| Who calls | the code signature of macOS (`SecCode`), process facts of `libproc` | 6.4: a name proves nothing |
| Copy before a change | `clonefile` | A folder of 20,000 items costs no space and about 0.2 seconds |
| Preview of photos, PDF, films and thumbnails | ImageIO, PDFKit, AVFoundation, QuickLookThumbnailing | Part of macOS. Only for kinds that cannot point to a server |
| SVG, web pages, mail | built, Werf draws them or shows the text | Quick Look loaded a picture from the web for one of them (D30) |
| Metadata in Info | `MDItem` of Spotlight | Part of macOS |
| Tags | the extended attribute of Finder, and `URLResourceValues` | What Finder itself reads |
| End of a program | `DispatchSource` process events | No looking once a second (P5) |
| Differences of lines | built, `LineDiff` | The one of the language has no lines around a change, and is slow for long files that differ much |
| Directory of a zip | built, about 200 lines | The package ends its list at a protected or broken item without an error, and does not tell names in code page 437 |
| Compare and "Make the Same" | built | They must use the plan, the queue and the undo of Werf |
| Words of git | the installed git, `status --porcelain=v2` | Its form is fixed for programs. A library would read repositories in its own way |
| A file that is being written | `DispatchSource` on the file, next to `FSEvents` | A file that stays open tells `FSEvents` nothing before it is closed |
| The box of a plugin | `sandbox-exec` of macOS with the profiles of the trial | macOS itself refuses, whatever the plugin does. Apple calls the command deprecated, and there is no other one for a program that is not an app. Werf tries it at each start and starts no plugin when it fails |
| The talk with a plugin | MCP Swift SDK with its transport over stdin and stdout, held to 4 MB per message | A thin layer of our own tells a message that is no JSON, or too large, from a process that ended |
| The side of a plugin | built, `plugins/protocol`, about 270 lines | A plugin needs four answers. The SDK would bring 14 packages into each |
| Checking a form against JSON Schema | built, about 70 lines, for tests only | No package is allowed for it. It fails on a word of the standard that it does not know |
| PDFs | PDFKit | Part of macOS |
| Front matter | built, about 90 lines | Only `type` and `date` with a simple value. A YAML reader is a package more |
| Searching notes | qmd of the user | The plugin only starts it |
| Tests | Swift Testing, `hdiutil`, `sandbox-exec` | Come with Xcode and macOS |
| Journal and recovery | built | No framework undoes or finishes a file change after a crash. The table of 6.2 is specific to Werf |
| Undo | built | `UndoManager` holds closures. Werf needs a plan that is checked and journaled again |
| File system in memory | built | Needed for the contract suite and for the rehearsal |
| Mutation test | built, one script | No maintained tool for Swift 6.4 was looked for; the script is about 100 lines |
