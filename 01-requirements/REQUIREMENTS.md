# Werf: requirements (step 1)

Status: draft. Approver: business owner (Barry). "People write" means human-dictated: the business owner decides what each requirement says; AI may help to write it down, word it and check it. Nothing here is invented by AI. Baseline: STANDARDS.md (all rows still proposed, see Q1).

Sources: "business owner, dictated 22 Dec 2026" is Barry's own word. "(accepted proposal)" is a proposal Claude made on 22 Dec 2026 to which Barry answered "Yes to all". "SAT default" is the default of the Personal App SAT, used because the dictation says nothing.

## 1. Purpose

Werf is a dual-pane file manager for macOS, an alternative to Forklift and Path Finder. It is for one user, Barry, who wants two folders in view, a good preview, a terminal that follows his folder, a stack for items to handle later, and room for plugins.

## 2. Scope

| In scope | Out of scope |
|---|---|
| Browsing and managing local files in two panes | Mounting cloud storage that has no app on the Mac (SFTP, S3, WebDAV): a plugin, not the core (WRF-R22) |
| Preview, embedded terminal, stack, trash, file operation queue, undo | Building Warp into Werf: Werf has its own terminal and can open Warp (WRF-R16) |
| Showing cloud drives that already sit in the Mac's cloud storage folder | Replacing Finder's open and save dialogs in other apps (section 7) |
| Tabs, saved workspaces, compare and sync, batch rename, zip browsing, tags, git status | Distribution through the App Store (section 7) |
| A plugin model | |

## 3. Actors

| Actor | Who | Note |
|---|---|---|
| User | Barry, the only user | Browses, copies, previews, deletes, configures |
| Embedded terminal | The shell or `claude` running in a Werf tab | Follows or does not follow the folder (WRF-R14, WRF-R15) |
| External terminal | Warp, Terminal or iTerm | Opened at a folder on request |
| Cloud drive apps | Dropbox, Google Drive, iCloud, OneDrive, pCloud Drive | Put their files on the Mac; Werf shows them |
| Plugin | Extra code that adds actions, previews, columns or sidebar sources | Can reach all files (Q3) |
| Other programs | Finder, Quick Look, git, AirDrop, Claude | Werf calls or shares data with them |

## 4. Requirements

| Id | Requirement | Source | Rationale |
|---|---|---|---|
| WRF-R01 | Werf shows two panes side by side by default. Each pane shows a folder and has its own selection. | business owner, dictated 22 Dec 2026 | Dual pane is the reason to have Werf next to Finder. |
| WRF-R02 | There is no separate single pane mode. One key collapses the second pane; the pane keeps its folder, and the same key brings it back. | business owner, dictated 22 Dec 2026 (accepted proposal) | Everything that beats Finder also works with one pane; two modes mean two layouts to design and test. |
| WRF-R03 | The two panes are in the upper part of the window and tabs are in the lower part. The tabs include a terminal and a preview, and more can be added. | business owner, dictated 22 Dec 2026 (accepted proposal) | Keeps the file lists and the tools in one window. |
| WRF-R04 | The user can always tell which pane is active: the other pane is dimmed a little, not fully greyed out, and the active pane has a coloured header or border. | business owner, dictated 22 Dec 2026 (accepted proposal) | The inactive pane is still read as the copy target. See Q16. |
| WRF-R05 | The Tab key switches between the panes. F5 copies the selection to the other pane and F6 moves it. | business owner, dictated 22 Dec 2026 (accepted proposal) | Familiar dual pane keys. |
| WRF-R06 | The user can drag and drop items between the two panes. | business owner, dictated 22 Dec 2026 | Basic dual pane behaviour. |
| WRF-R07 | Above the panes there is a row of buttons for typical places. The default places include Downloads and Home, and Applications (to confirm, Q18). | business owner, dictated 22 Dec 2026 | One click to the usual folders. |
| WRF-R08 | The user can change the list of places: add, remove and reorder. | business owner, dictated 22 Dec 2026 | The list is personal. |
| WRF-R09 | The list view can show the size of each folder. | business owner, 27 Nov 2026 wish list (kept in the README) | Finder does not do this well. |
| WRF-R10 | The user can turn hidden files on and off. | business owner, dictated 22 Dec 2026 (accepted proposal) | Common need. |
| WRF-R11 | Werf has a good preview window. Previews run through Quick Look, so every file type the Mac can preview works. | business owner, dictated 22 Dec 2026 (accepted proposal) | Path Finder does this well; Quick Look covers many types. |
| WRF-R12 | On top of Quick Look, Markdown is shown rendered and code is shown highlighted. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry works with Markdown and code. |
| WRF-R13 | Werf runs its own terminal in a tab, with zsh or `claude` in it. | business owner, dictated 22 Dec 2026 (accepted proposal) | Warp cannot be built into another app. |
| WRF-R14 | The terminal follows the folder selected in the active pane, but only when the shell waits at its prompt. Werf never sends `cd` into a running command. | business owner, dictated 22 Dec 2026 (accepted proposal) | Following saves typing; typing into a running command is dangerous. |
| WRF-R15 | The Claude tab starts in a default folder and does not follow the selection. When the selected folder differs, it shows "you're now in X, start a new session there?". | business owner, dictated 22 Dec 2026 (accepted proposal) | A running Claude session should not change folder by itself. See Q17. |
| WRF-R16 | An action "Open in" opens an external terminal at the folder. The user chooses the terminal: Warp, Terminal or iTerm. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry wants Warp where possible. |
| WRF-R17 | Werf shows the cloud drives that the Mac already provides (Dropbox, Google Drive, iCloud, OneDrive) as ordinary locations. Werf does not mount them itself. | business owner, dictated 22 Dec 2026 (accepted proposal) | The drive apps already do the mounting. |
| WRF-R18 | A file that is only online shows as online only. | business owner, dictated 22 Dec 2026 (accepted proposal) | The user must see what is local. |
| WRF-R19 | The preview never downloads a large online only file without the user asking. | business owner, dictated 22 Dec 2026 (accepted proposal) | Avoids quiet downloads and data cost. "Large" is open, Q4. |
| WRF-R20 | The user has the actions "keep offline" and "remove download" on cloud files. | business owner, dictated 22 Dec 2026 (accepted proposal) | Control over local space. |
| WRF-R21 | pCloud works through the pCloud Drive app, in the same way as the other cloud drives. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry named pCloud. |
| WRF-R22 | Mounting storage that has no app on the Mac (SFTP, S3, WebDAV) is not in the core. It can be added by a plugin. | business owner, dictated 22 Dec 2026 (accepted proposal) | Keeps the core small. |
| WRF-R23 | Werf works with plugins. A plugin can act on a selection, add a preview, add a column and add a sidebar source. | business owner, dictated 22 Dec 2026 | Extensibility was asked for from the start. The model is defined early. |
| WRF-R24 | Werf has a stack: a temporary place where the user puts items to do something with them afterwards. | business owner, dictated 22 Dec 2026 | Like the Path Finder stack. |
| WRF-R25 | The stack is kept across restarts of Werf. | business owner, dictated 22 Dec 2026 (accepted proposal) | Items must not vanish. |
| WRF-R26 | The user can do these actions on everything in the stack: move here, copy here, zip, send to Claude, AirDrop. | business owner, dictated 22 Dec 2026 (accepted proposal) | The reason to collect items. See Q21. |
| WRF-R27 | Right-click delete is available. "Move to Trash" is the default. "Delete now" needs a confirmation. | business owner, dictated 22 Dec 2026 (accepted proposal) | Safe by default (STD-14). See Q12. |
| WRF-R28 | The trash is visible in Werf with its size and an "Empty" button. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry asked for a clear trash bin. |
| WRF-R29 | Werf stays stable over long use: it is still responsive after a stated number of days, and its memory stays under a stated limit, measured the way the Path Finder memory log does now. The numbers are open, Q2. | business owner, dictated 22 Dec 2026 (accepted proposal; the example "7 days" is not a decision) | Stability is the most important wish. |
| WRF-R30 | Copies and moves run in the background, with progress and pause, through a file operation queue. | business owner, dictated 22 Dec 2026 (accepted proposal) | The window stays usable during big copies. |
| WRF-R31 | When a name clashes, Werf asks: replace, skip, keep both or compare. | business owner, dictated 22 Dec 2026 (accepted proposal) | No silent overwrite (STD-14). |
| WRF-R32 | Cmd-Z undoes a move, a rename and a move to the Trash. | business owner, dictated 22 Dec 2026 (accepted proposal) | Mistakes happen. See Q13. |
| WRF-R33 | Werf has a command palette. | business owner, dictated 22 Dec 2026 (accepted proposal) | Keyboard first. |
| WRF-R34 | The user can filter the list by typing. | business owner, dictated 22 Dec 2026 (accepted proposal) | Keyboard first. |
| WRF-R35 | The user can go to a folder by typing its path or name. | business owner, dictated 22 Dec 2026 (accepted proposal) | Keyboard first. |
| WRF-R36 | Every action is reachable from the keyboard, and the whole window can be navigated by keyboard. | STD-04 (proposed); business owner, dictated 22 Dec 2026 (accepted proposal) | Keyboard first principle. |
| WRF-R37 | Each pane has tabs. | business owner, dictated 22 Dec 2026 (accepted proposal) | Several folders per pane. |
| WRF-R38 | The user can save a workspace, a fixed pair of folders, and open it again. | business owner, dictated 22 Dec 2026 (accepted proposal) | Quick return to a working set. |
| WRF-R39 | The user can compare and sync two folders. | business owner, dictated 22 Dec 2026 (accepted proposal) | Common dual pane task. See Q14. |
| WRF-R40 | The user can rename many items at once (batch rename). | business owner, dictated 22 Dec 2026 (accepted proposal) | Wanted extra. |
| WRF-R41 | The user can browse a zip file like a folder. | business owner, dictated 22 Dec 2026 (accepted proposal) | Wanted extra. |
| WRF-R42 | Finder tags are shown and can be set. | business owner, dictated 22 Dec 2026 (accepted proposal) | Wanted extra. |
| WRF-R43 | The list can show the git status of files in a repository. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry works in repositories. |
| WRF-R44 | Places, terminal choice, panes, columns, shortcuts and thresholds are settings the user can change. | STD-03 (proposed); business owner, dictated 22 Dec 2026 | Configuration over code. |

## 5. Process steps (user flows)

| Id | Step | Actor | Requirements | Failure exits |
|---|---|---|---|---|
| FLOW.01 | User browses in two panes, switches the active pane, jumps to a place and changes the view (sizes, hidden files, git status, tags) | User | WRF-R01, WRF-R03, WRF-R04, WRF-R05, WRF-R07, WRF-R09, WRF-R10, WRF-R42, WRF-R43 | folder cannot be read (no access): the pane says so and keeps the old folder, see Q22; place no longer exists: the button shows it is missing |
| FLOW.02 | User collapses and restores the second pane | User | WRF-R02 | folder of the collapsed pane is gone on restore: the pane shows its nearest existing parent |
| FLOW.03 | User copies or moves items to the other pane (keys or drag and drop), resolves name clashes, and undoes | User | WRF-R05, WRF-R06, WRF-R30, WRF-R31, WRF-R32 | name clash: ask; disk full or no permission: the queue item stops and says why, nothing is lost; user cancels: nothing is changed |
| FLOW.04 | User previews a file | User, Quick Look | WRF-R11, WRF-R12, WRF-R18, WRF-R19 | no preview possible: the preview says so; file is online only and large: asks before downloading |
| FLOW.05 | User works in the terminal at the selected folder, or opens an external terminal | User, Embedded terminal, External terminal | WRF-R13, WRF-R14, WRF-R15, WRF-R16 | shell is busy: no cd is sent; Claude tab in another folder: shows the question; chosen external terminal not installed: Werf says so and offers another |
| FLOW.06 | User uses files on a cloud drive | User, Cloud drive apps | WRF-R17, WRF-R18, WRF-R19, WRF-R20, WRF-R21 | drive app not running or signed out: the location shows as unavailable; download fails: the file stays online only and the error is shown |
| FLOW.07 | User collects items on the stack and acts on them | User | WRF-R24, WRF-R25, WRF-R26 | an item has been moved or deleted since: it is shown as missing and skipped; action fails for one item: the others go on and the failure is listed |
| FLOW.08 | User deletes items and empties the Trash | User | WRF-R27, WRF-R28, WRF-R32 | Trash not available for that volume: offers "Delete now" with confirmation, see Q12; user declines the confirmation: nothing is deleted |
| FLOW.09 | User finds and goes by keyboard (palette, filter, go to folder) | User | WRF-R33, WRF-R34, WRF-R35, WRF-R36 | no match: says so; typed folder does not exist: says so and stays |
| FLOW.10 | User opens tabs in a pane and saves or opens a workspace | User | WRF-R37, WRF-R38 | a folder of the workspace is gone: that pane opens at the nearest existing parent and says so |
| FLOW.11 | User compares and syncs two folders | User | WRF-R39, WRF-R30, WRF-R31 | differences cannot be read: says which; user cancels before the sync: nothing is changed |
| FLOW.12 | User renames in batch, browses a zip, or sets tags | User | WRF-R40, WRF-R41, WRF-R42 | new names clash or are invalid: the rename is refused before anything changes; zip is damaged or protected: says so |
| FLOW.13 | User installs and uses a plugin | User, Plugin | WRF-R22, WRF-R23 | plugin fails: Werf keeps running and says which plugin failed; approval needed: see Q3 |
| FLOW.14 | User changes settings (places, terminal, panes, columns, shortcuts) | User | WRF-R08, WRF-R44 | invalid value or shortcut clash: refused with the reason; a place that does not exist is kept and shown as missing |

## 6. Quality targets

Dictated: WRF-R29. The others are the Personal App SAT's NFR catalogue; the SAT default is used and the dictation says nothing on them. Where the SAT default has no number, the number is a question. Every item of the SAT is stated here or in Q11.

| Id | Target | Source |
|---|---|---|
| WRF-R45 | Launch to usable, and each main action (open a folder, copy, preview, filter), is below a stated time on a stated machine with a stated data volume. Numbers: Q5. Measured by measurement. | SAT default (performance) |
| WRF-R46 | Werf is designed for a stated largest data volume (items in a folder, files in a tree, size of the stack and the queue). Number: Q6. Measured by load. | SAT default (capacity) |
| WRF-R47 | CPU and memory at rest are below stated limits. Numbers: Q7 (together with WRF-R29). Measured by measurement. | SAT default (resource use, NAT-12) |
| WRF-R48 | It is stated how Werf's own data (settings, places, stack, workspaces) is backed up and restored, and the restore is tested by a person. | SAT default (recovery) |
| WRF-R49 | Everything works without a network. Each network source (cloud drives) and each outside program (external terminal, git, Claude) has a fallback when it is missing (NAT-08). Measured by test. | SAT default (fault tolerance) |
| WRF-R50 | No item is ever lost: file operations are atomic where the file system allows, and an interrupted copy or move leaves the source intact. Changes made outside Werf while it runs are noticed and shown. Measured by test (NAT-06, NAT-07, STD-14). | SAT default (data integrity) |
| WRF-R51 | Dates, modified times and any timer in Werf are right after sleep, wake, restart, a time zone change and DST, within a stated tolerance (NAT-09). Tolerance: Q9. Measured by test. | SAT default (time correctness) |
| WRF-R52 | The OWASP Top 10 are checked on the specifications and the build. Outside commands and files, and plugins, are treated as untrusted. Werf's state files are readable by the user only. Measured by review. | SAT default (security) |
| WRF-R53 | It is stated which data may leave the device and to whom. By default nothing leaves the device. Measured by review. Open points: Q10. | SAT default (privacy) |
| WRF-R54 | Compatibility is stated: minimum macOS version 27.0, local signing for personal use, Full Disk Access needed, and the programs Werf depends on (NAT-17, STD-08, STD-13). Checked by a person. | SAT default (compatibility) |
| WRF-R55 | The main tasks of the stories can be done without a manual, and errors say what to do. Checked by a person. | SAT default (usability), STD-02 |
| WRF-R56 | Every control has a VoiceOver label; system text size is respected where macOS offers it; light and dark mode work; nothing is shown by colour alone (NAT-13, STD-06). Measured by test. | SAT default (accessibility, channel macos) |
| WRF-R57 | Own test line coverage of the shared core is 80% or more, and the compiler's strict concurrency checks pass (NAT-03, STD-12). Measured by measurement. | SAT default (maintainability) |

## 7. Known limits

- Finder's open and save dialogs in other apps stay Finder's. Werf cannot replace them. (business owner, dictated 22 Dec 2026, accepted proposal)
- Werf needs Full Disk Access, so it cannot go in the App Store. (business owner, dictated 22 Dec 2026, accepted proposal; see STD-08)
- Warp cannot be built into Werf; Werf opens it at a folder instead (WRF-R16).
- Cloud storage without a Mac app is not mounted by the core (WRF-R22).

## 8. Open questions

In [QUESTIONS.md](QUESTIONS.md), ids Q1, Q2, ... Each with a proposed answer from the AI check; the business owner decides.
