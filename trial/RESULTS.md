# Phase 0: results of the trial app

The open tests of [ARCHITECTURE.md](../02-architecture/ARCHITECTURE.md), section 9.2, on macOS 27.2 with Claude Code 2.1.357. Made-up files only. The architecture is updated once, when all tests have a result; until then this file is the record.

Build: `trial/build.sh`. The app is throwaway and not the start of Werf.

## Done, 23 Dec 2026

| Test | Result | What it means |
|---|---|---|
| Does an Enter sent by a program carry its mark | **Yes**, in all five ways tried, also when the sender sets its process number to 0. Sent to the app directly. A real key and screen sharing are still to do | the barrier of 6.5 can stay |
| A press on "Run" through the accessibility interface | **Can be told apart**: no key or click is behind it | as designed |
| Quick Look of a web page that points to a test server | **Fails**: it loaded a picture and a style sheet | web pages are shown as text, the fallback of 9.2 |
| Quick Look of a mail that points to a test server | no connection in 15 seconds; whether the mail was drawn is not checked | to repeat with a look at the screen |
| Session file while a question is open | `status` is `waiting` and `waitingFor` is `permission prompt`, in the file by the time the test looked, within half a second | the file is a second source next to the hook report |
| `/clear` | the process stays, the session file and the hooks get the new session id | as designed in 6.4 |
| Text pasted while a question is open | it lands in the message field; the question stays open and nothing is answered | safer than feared; the rule of WRF-R89 (copy instead) can stay |
| Which Claude Code calls | the process above the helper is the right session. `CLAUDE_PID` is **wrong** for a session that another session started: it names the outer one | use the chain of processes, never the value |
| The plugin for one tab (`--plugin-dir`) | loads; hooks and the connection start once; a failed command has its own report; a refusal has none | as designed in 5.5 |
| The plugin installed from a folder on this Mac, in a separate test configuration | install and take out work with Claude Code's own commands; a copy is also written to its cache | after an update of Werf the version must change; check for double reports with a session is still to do |
| Rename without replacing, Dropbox and iCloud Drive | a taken name is refused, a free name works | as designed in 6.2 |
| Trash, Dropbox and iCloud Drive | works, and the item can be put back. iCloud Drive has a Trash of its own | the journal keeps the place in the Trash, as designed |
| `git status` in a cloud folder with online only files | **Fails** in both drives: all three files were downloaded | git is not asked in cloud drives, the fallback of 9.2 |
| Drag out to Finder | one file and three files are **moved**; with copy only they are copied; a promised file arrives after 2 seconds | as designed: Finder chooses |
| Drag out to a mail page in Chrome | one and three files are copied, the originals stay. A promised file is **refused** and never asked for | a promise is not enough for an online only file; the plain file of an online only item is tested next |
| An online only file of 3 MB, offered as a plain file, to a page in Chrome | reported as copied; the file was downloaded within 3 seconds after the drop, twice, and the owner saw the complete attachment | no promise is needed: Werf can offer the plain file (question S3 of step 3) |
| What the other application reports after a drag | a page in Chrome that did nothing with the files reported "move" for one and for three files; the originals were still there | the report proves nothing: Werf never deletes an item, and never lists a move, because of it (6.12 says the first; the second is to be added) |
| Drag in from Finder | one file arrives. Finder adds the type `com.apple.finder.node`; other apps that do not could be told apart | certain enough for the rule of WRF-R06: a browser does not add it |
| Drag in an attachment from a mail page in Chrome | arrives as a promised file, complete, with the download mark. It has no Finder type | as designed in 6.12; a page picture in a browser uses the same way and was not seen separately |
| A real Enter, a real click and a real press on "Run" | no sending process | the barrier of 6.5 lets the user through |
| Favorites, read by the app | refused without Full Disk Access; with it all 8 are read and found | as designed (S1) |
| Full Disk Access of the app and of programs in its terminal, on a file that needs it | with access: the app yes; a program started in the normal way yes; a program started with its own rights (A3) no | A3 works: programs in the terminal do not get the access of Werf |

## Still to do

| Test | Needs |
|---|---|
| Drag in from and out to a mail app | the owner, with the trial app |
| An Enter through screen sharing | the owner |
| Google Drive; pCloud | their apps running, and the drive mounted |
| SwiftTerm with Claude Code | a next version of the trial app |
| Copies with a session that edits, fails, is refused or interrupted; two sessions in one folder; a made-up report about a protected place | a next version of the helper |
| Double reports with the plugin installed and loaded for one tab | a small session |
| Rename and Trash on a network disk; Warp, Terminal and iTerm open a folder | a network disk; the owner's screen |
