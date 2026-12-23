# Tests before the architecture (step 2)

Done on 23 Dec 2026 on Barry's Mac (macOS 27.2.1, Swift 6.4.4, Claude Code 2.1.357). Barry's own files and settings were only read; everything that writes ran in a temporary folder with made-up files. Nothing here names a private file.

## Results

| # | Test | From | Result | What it means |
|---|---|---|---|---|
| S1 | Read Finder's favorites | WRF-R66, Q26 | **Passed.** The list is `~/Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.FavoriteItems.sfl4`, a keyed archive with a bookmark per item. All 8 items resolved with public Foundation calls. The format is undocumented. | Read it as planned, keep the last good list (WRF-R66). Run from a terminal: whether an app needs Full Disk Access for it is not tested. |
| S2 | Read Finder's recent documents | WRF-R66 | **Partly.** `RecentDocuments.sfl4` has the same format; 8 of 10 items resolved, 2 point to files that could not be resolved. No list of recent folders was found there. | Skip what does not resolve. Recent folders come from Werf's own history, or another source: a question. |
| S3 | Online only state of cloud files | WRF-R17, WRF-R18, WRF-R09 | **Passed** for Dropbox, Google Drive and iCloud Drive: 400 files each in about 0.5 s. `ubiquitousItemDownloadingStatus` and the file flag `SF_DATALESS` agree on every file. Reading the state downloads nothing. | One way for all three drives. |
| S4 | pCloud | WRF-R21 | **Not tested.** pCloud Drive was not running; `~/pCloud Drive` was empty. | Test when it runs. Until then it is an ordinary location without online only state. |
| S5 | Keep offline, remove download, thumbnails without a download | WRF-R19, WRF-R20 | **Not tested.** It would change the state of Barry's own files or put test files in his cloud. | Test with one made-up file per drive, after Barry's yes. |
| S6 | Session list | WRF-R85, Q35 | **Passed.** Each running session has `~/.claude/sessions/<pid>.json` with session id, folder, name, kind (`interactive` or `bg`), `status` and the time of the last change. Seen: `busy`, `idle`, `shell`. A `waitingFor` field was looked for and was empty in all five. Some sessions were idle for days but alive. The files are not a documented interface. Next to them are `.key` files that Werf must never read. | Read only these files, check that the process lives, and show "unknown" for a state Werf does not know. How a session that waits for an answer looks is still to be tested. Finished sessions of the last 24 hours need Werf's own record. |
| S7 | A request in the one bar without tools | WRF-R78, round 2 (K3) | **Passed, twice.** `claude -p --model haiku --tools "" --strict-mcp-config --safe-mode --no-session-persistence --json-schema ...` started with no built-in tools except the structured answer, no connections and no memory, on the subscription login (no API key). A file text that ordered a command, a web request and a deletion was ignored: nothing ran, and the plan held only the right file. 3.3 and 3.7 s. | The one bar works as required. Even if the model were tricked, it has nothing to run a command with; only the plan could be wrong, and the user sees that. |
| S8 | Who calls Werf | WRF-R82, V10 | **Passed.** A local connection (MCP, a small program that Claude Code starts) gets the session id and the process id of the session in its environment (`CLAUDE_CODE_SESSION_ID`, `CLAUDE_PID`). | Enough to name the session and its folder. It is not proof: another program can set the same values. Werf can check that the process exists and is Claude Code. |
| S9 | What a session changes, with its own file editing | WRF-R84 | **Passed.** A hook reports each tool call with the session id, before and after. After an edit it holds the path and the original text. | Werf can list the change and put it back. |
| S10 | What a session changes with a command | WRF-R84, V11 | **Passed for the notice.** The hook reports the command before it runs (`rm b.txt && mv c.txt d.txt`), but not which files it touches. | See S11. |
| S11 | A copy of the folder just before a command | WRF-R84, V11 | **Passed.** `clonefile` copies a folder in no time on the same disk: 1,000 files in 0.01 s, 20,000 files in 0.14 s, with almost no disk space. A file deleted afterwards was still in the copy. | Werf could put back much of what a command deletes inside the session's folder, more than V11 promises. Not outside that folder, on another disk, or for sessions without the hook. A choice for the architecture. |
| S12 | Changes made outside Werf | WRF-R50, WRF-R75 | **Passed.** File events reported a new file within about 0.1 s, with its name but not which program wrote it. | The 2 seconds of WRF-R50 are met on a local disk. "Claude is writing" needs the hook or the session list. |
| S13 | Full Disk Access of programs in a Werf terminal | section 7, K11 | **Not tested, needs the app.** A sign: in Quadrant's tests (S14 there) macOS gave the calendar access to Warp, not to the program inside it. | Assume that programs in a Werf terminal get Werf's access, until a test shows otherwise. |

## Still to test

| # | Test | Needs |
|---|---|---|
| S4 | pCloud: what macOS says about its files | pCloud Drive running |
| S5 | Keep offline, remove download, thumbnails | Barry's yes to one made-up file per drive |
| S6b | How the session file looks while a session waits for an answer | a session that waits |
| S13 | Full Disk Access in a Werf terminal; refusing an Enter that a program sends | a first small app |
