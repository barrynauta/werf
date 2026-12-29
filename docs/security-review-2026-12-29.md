# Security review of Werf, 29 Dec 2026

The build of run 5b (main, b878463), read by source only: nothing was built or run. Two reviewers read the code, one for the connection with Claude Code and one for hostile files. Claude checked their main findings in the code. The repairs are in [US-44](../03-stories/US-44.md) and [US-45](../03-stories/US-45.md).

## What the user trusts Werf with

Werf runs outside the sandbox, often with Full Disk Access, so it can do what the user can. The user trusts it with three things: the files are not lost or leaked, a Claude session only proposes and the user's own Enter runs it, and a strange file, zip, repository or name stays harmless. The realistic attackers are a Claude session that follows text injected through a file or a web page, and another program on the Mac with the user's rights but without the user's privacy permissions (Documents, Desktop, Full Disk Access). There is no remote attacker: nothing listens on the network.

## Findings

Paths are relative to `Sources/` of the build.

| # | Severity | Where | What | Story |
|---|---|---|---|---|
| C1 | medium | `WerfCore/Sessions.swift:216` | Every `SessionStart` report with source `startup` or `resume` overwrites the start folder. A Bash command of a session can start WerfLink as a hook with a made-up report; its parent is the real Claude Code, so the caller check passes. The session then claims a folder on the list "Always allow" and gets access without the question | US-44 AC1 to AC4 |
| C2 | medium | `WerfSystem/LinkSocket.swift` (`connect`), `WerfSystem/CopyMaker.swift` | WerfLink does not check who listens at `link.sock`. When Werf is closed, another program can listen there, receive every command and path from hooks and tools, and have the hook copy files with the rights of the session to any new folder | US-44 AC5 to AC7 |
| C3 | low | `Werf/Model/LinkDesk.swift:324, 356`, `WerfCore/SessionTools.swift:128` | `open_folder`, `add_to_stack` and `show_plan` skip the asked-folders check that `look` has: a session can cause a macOS question for Documents or Desktop, and learn whether a path exists | US-44 AC8 to AC10 |
| C4 | low | `WerfSystem/Callers.swift:26`, `WerfSystem/Processes.swift:65` | The notice for an unknown program shows a name that the program chooses | US-44 AC11 |
| C5 | open | `WerfLink/Shell.swift:23` | The shell in a Werf tab disclaims Werf's responsibility, so it should have no Full Disk Access. Correct in the code, but only a test proves it | US-44 AC12 |
| C6 | open | `Werf/Views/TerminalScreen.swift:80` | Answers of the terminal library to terminal queries go to the shell; a file shown with `cat` might type at the prompt. The library itself was not read | US-44 AC13 |
| F1 | low | `WerfCore/Search.swift:93` | The Spotlight escape goes per character: a quote with an accent mark after it is one character and is not escaped, so a tag name can widen a search (read only) | US-45 AC4 |
| F2 | low | `WerfSystem/CopyMaker.swift:14, 33, 36` | The earlier version follows links: a repository with `notes.txt` leading to `~/.aws/credentials` gets that file copied into `versions/` for 7 days | US-45 AC1, AC2 |
| F3 | low | `WerfCore/Changes.swift:9` | The id and name of a version in `changes.jsonl` are not checked; a made-up `../` id leads a removal out of `versions/`. Needs the user's rights already | US-45 AC3 |
| F4 | low | `Werf/Model/PreviewReader.swift:41` | The preview opens a named pipe and waits for it | US-45 AC9 |
| F5 | low | `WerfCore/Zip.swift:41, 325` | No limit on the number of entries, and a lookup through the whole list: a small zip can hang the window | US-45 AC5, AC6 |
| F6 | low | `WerfCore/ItemPath.swift:82` | Look-alike blanks (no-break space, U+2800, U+3164) are not shown: `invoice.pdf` + blanks + `.app` looks like a PDF | US-45 AC7, AC8 |
| F7 | low | `WerfSystem/FinderTags.swift:14` | The tag attribute is read without a size limit, for every listed file | US-45 AC10 |
| F8 | low | `WerfSystem/RealFileSystem.swift:67` | A file step acts on a path; a parent folder swapped for a link between check and act leads elsewhere. Needs a program that acts at that moment | known limit |
| F9 | info | `WerfSystem/LinkSocket.swift:43` | A home folder path of 104 bytes or more makes the socket fail without a message | none |
| F10 | info | `Werf/Model/Lanes.swift:50` | `mayFollow` judges the link text only, not the real path | none, covered by C3's real-path check where it matters |

The list of secret files of 6.10 (`.env*`, `*.pem`, `id_*` …) is not built. It guards the contents that requests in plain words send (I6), and those come with phase 5 of ARCHITECTURE.md 8.1; no tool of the connection returns contents.

## What holds

- **Git:** every call switches off the file monitor, hooks and filters (also from included settings), drops every `GIT_*` variable, starts git from a fixed path without a shell, and gives up after 10 seconds. `safe.directory` is left as it is.
- **Zip:** names with `/` at the start or `..` are refused, links are made last and may not leave, setuid goes, size lies stop the unpacking, encrypted zips are refused, and the quarantine mark goes onto everything unpacked, also for a preview.
- **Previews:** no web view. HTML is shown as text, Markdown loads no remote picture, and a link opens only an http(s) address in the browser.
- **The user's Enter:** a press or click that another program sent is refused; a setting widened in a file falls back to the safe value.
- **Connection, towards Werf:** same user, WerfLink checked by its signature through the audit token, 4 MB per message, fixed message types, at most 64 connections, the hook never blocks Claude.
- **Plans:** five kinds of steps, nothing into Werf's own folders or `~/.claude` (also through links), at most 2,000 steps, and only the user's real Enter runs one.
- **Own data:** folders 0700 and files 0600, the log without names or paths, broken files set aside without a crash.
- **The installed build:** signed with the local certificate, hardened runtime, no entitlements; the Werf plugin is not installed for the user, only loaded in Werf tabs.
