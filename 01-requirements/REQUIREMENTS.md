# Werf: requirements (step 1)

Status: draft. Approver: business owner (Barry). "People write" means human-dictated: the business owner decides what each requirement says; AI may help to write it down, word it and check it. Nothing here is invented by AI. Baseline: STANDARDS.md (approved 22 Dec 2026, Q1). The answers to Q1 to Q33 are worked in (23 Dec 2026); a requirement that an answer changed names the question.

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
| A plugin model | A separate image browser: the icon view and the preview cover it (WRF-R64, WRF-R65); it can become a plugin |

## 3. Actors

| Actor | Who | Note |
|---|---|---|
| User | Barry, the only user | Browses, copies, previews, deletes, configures |
| Embedded terminal | The shell or `claude` running in a Werf tab | Follows or does not follow the folder (WRF-R14, WRF-R15) |
| External terminal | Warp, Terminal or iTerm | Opened at a folder on request |
| Cloud drive apps | Dropbox, Google Drive, iCloud, OneDrive, pCloud Drive | Put their files on the Mac; Werf shows them |
| Plugin | Extra code that adds actions, previews, columns or sidebar sources | Can reach all files; the user approves each plugin once (Q3) |
| Other programs | Finder, Quick Look, git, AirDrop, Claude | Werf calls or shares data with them |

## 4. Requirements

| Id | Requirement | Source | Rationale |
|---|---|---|---|
| WRF-R01 | Werf shows two panes side by side by default. Each pane shows a folder and has its own selection. | business owner, dictated 22 Dec 2026 | Dual pane is the reason to have Werf next to Finder. |
| WRF-R02 | There is no separate single pane mode. One key, Cmd-\ by default (a setting, Q15), collapses the second pane; the pane keeps its folder, and the same key brings it back. | business owner, dictated 22 Dec 2026 (accepted proposal) | Everything that beats Finder also works with one pane; two modes mean two layouts to design and test. |
| WRF-R03 | The two panes are in the upper part of the window and tabs are in the lower part. The tabs include a terminal and a preview, and more can be added. There can be any number of terminal and Claude tabs, each with its own folder setting (Q19). | business owner, dictated 22 Dec 2026 (accepted proposal) | Keeps the file lists and the tools in one window. |
| WRF-R04 | The user can always tell which pane is active: the other pane is dimmed a little, not fully greyed out, and the active pane has a coloured header and a bold title, so the difference never depends on colour alone. The inactive pane is shown at 70% strength; contrast follows the HIG. (Q16) | business owner, dictated 22 Dec 2026 (accepted proposal) | The inactive pane is still read as the copy target. |
| WRF-R05 | The Tab key switches between the panes. F5 copies the selection to the other pane and F6 moves it. Every other shortcut is a setting; no further Path Finder or ForkLift shortcuts are copied (Q20). | business owner, dictated 22 Dec 2026 (accepted proposal) | Familiar dual pane keys. |
| WRF-R06 | The user can drag and drop items between the two panes. | business owner, dictated 22 Dec 2026 | Basic dual pane behaviour. |
| WRF-R07 | Above the panes there is a row of buttons for typical places. The default places are Home, Downloads, Documents, Desktop and Applications, plus the cloud drives found (Q18). | business owner, dictated 22 Dec 2026 | One click to the usual folders. |
| WRF-R08 | The user can change the list of places: add, remove and reorder. | business owner, dictated 22 Dec 2026 | The list is personal. |
| WRF-R09 | The list view can show the size of each folder. | business owner, 27 Nov 2026 wish list (kept in the README) | Finder does not do this well. |
| WRF-R10 | The user can turn hidden files on and off with a button in the toolbar, which shows whether they are on. | business owner, dictated 22 Dec 2026 (accepted proposal); button dictated 23 Dec 2026 | Common need. |
| WRF-R11 | Werf has a good preview window. Previews run through Quick Look, so every file type the Mac can preview works. A Quick Look button in the toolbar opens the preview of the selection (Q25). | business owner, dictated 22 Dec 2026 (accepted proposal) | Path Finder does this well; Quick Look covers many types. |
| WRF-R12 | On top of Quick Look, Markdown is shown rendered and code is shown highlighted. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry works with Markdown and code. |
| WRF-R13 | Werf runs its own terminal in a tab, with zsh or `claude` in it. | business owner, dictated 22 Dec 2026 (accepted proposal) | Warp cannot be built into another app. |
| WRF-R14 | The terminal follows the folder selected in the active pane, but only when the shell waits at its prompt. Werf never sends `cd` into a running command. | business owner, dictated 22 Dec 2026 (accepted proposal) | Following saves typing; typing into a running command is dangerous. |
| WRF-R15 | The Claude tab starts in a default folder (the home folder, a setting) and does not follow the selection. When the selected folder differs, it shows "you're now in X, start a new session there?". "Yes" opens a new Claude session in that folder next to the old one; the running session is not ended (Q17). | business owner, dictated 22 Dec 2026 (accepted proposal) | A running Claude session should not change folder by itself. |
| WRF-R16 | An action "Open in" opens an external terminal at the folder. The user chooses the terminal: Warp, Terminal or iTerm. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry wants Warp where possible. |
| WRF-R17 | Werf shows the cloud drives that the Mac already provides (Dropbox, Google Drive, iCloud, OneDrive) as ordinary locations. Werf does not mount them itself. | business owner, dictated 22 Dec 2026 (accepted proposal) | The drive apps already do the mounting. |
| WRF-R18 | A file that is only online shows as online only. | business owner, dictated 22 Dec 2026 (accepted proposal) | The user must see what is local. |
| WRF-R19 | The preview never downloads an online only file above 10 MB (a setting) without asking first. A smaller file is downloaded for the preview (Q4). | business owner, dictated 22 Dec 2026 (accepted proposal) | Avoids quiet downloads and data cost. |
| WRF-R20 | The user has the actions "keep offline" and "remove download" on cloud files. | business owner, dictated 22 Dec 2026 (accepted proposal) | Control over local space. |
| WRF-R21 | pCloud works through the pCloud Drive app, in the same way as the other cloud drives. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry named pCloud. |
| WRF-R22 | Mounting storage that has no app on the Mac (SFTP, S3, WebDAV) is not in the core. It can be added by a plugin. | business owner, dictated 22 Dec 2026 (accepted proposal) | Keeps the core small. |
| WRF-R23 | Werf works with plugins. A plugin can act on a selection, add a preview, add a column and add a sidebar source. The user approves each plugin once, sees which of these kinds it uses, and can switch it off (Q3). | business owner, dictated 22 Dec 2026 | Extensibility was asked for from the start. The model is defined early. |
| WRF-R24 | Werf has a stack: a temporary place where the user puts items to do something with them afterwards. | business owner, dictated 22 Dec 2026 | Like the Path Finder stack. |
| WRF-R25 | The stack is kept across restarts of Werf. | business owner, dictated 22 Dec 2026 (accepted proposal) | Items must not vanish. |
| WRF-R26 | The user can do these actions on everything in the stack: move here, copy here, zip, send to Claude, AirDrop. "Send to Claude" puts the paths, not the contents, in the Claude tab as text the user can edit before sending; Claude can then read a file from its path (Q21). | business owner, dictated 22 Dec 2026 (accepted proposal) | The reason to collect items. |
| WRF-R27 | Right-click delete is available. "Move to Trash" is the default. "Delete now" needs a confirmation. On a volume without a Trash, Werf offers only "Delete now", with a confirmation that says it cannot be undone (Q12). | business owner, dictated 22 Dec 2026 (accepted proposal) | Safe by default (STD-14). |
| WRF-R28 | The trash is visible in Werf with its size and an "Empty" button. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry asked for a clear trash bin. |
| WRF-R29 | Werf stays stable over long use: after 7 days of continuous running a click on a file shows its selection within 200 ms, and memory stays below 500 MB with two panes of 10,000 items. Measured with a memory log sampled every minute (Q2). | business owner, dictated 22 Dec 2026 (accepted proposal); numbers accepted 22 Dec 2026 (Q2) | Stability is the most important wish. |
| WRF-R30 | Copies and moves run in the background, with progress and pause, through a file operation queue. | business owner, dictated 22 Dec 2026 (accepted proposal) | The window stays usable during big copies. |
| WRF-R31 | When a name clashes, Werf asks: replace, skip, keep both or compare. | business owner, dictated 22 Dec 2026 (accepted proposal) | No silent overwrite (STD-14). |
| WRF-R32 | Cmd-Z undoes a move, a rename and a move to the Trash, without a limit on the number of steps within a session. Undo does not survive a restart, and an emptied Trash cannot be undone (Q13). | business owner, dictated 22 Dec 2026 (accepted proposal) | Mistakes happen. |
| WRF-R33 | Werf has a command palette. | business owner, dictated 22 Dec 2026 (accepted proposal) | Keyboard first. |
| WRF-R34 | The user can filter the list by typing. | business owner, dictated 22 Dec 2026 (accepted proposal) | Keyboard first. |
| WRF-R35 | The user can go to a folder by typing its path or name, with a menu item "Go to Folder" and a shortcut, Cmd-Shift-G by default as in Finder (a setting). | business owner, dictated 22 Dec 2026 (accepted proposal) and 23 Dec 2026 (the default shortcut added by Claude) | Keyboard first. |
| WRF-R36 | Every action is reachable from the keyboard, and the whole window can be navigated by keyboard. | STD-04; business owner, dictated 22 Dec 2026 (accepted proposal) | Keyboard first principle. |
| WRF-R37 | Each pane has tabs. | business owner, dictated 22 Dec 2026 (accepted proposal) | Several folders per pane. |
| WRF-R38 | The user can save a workspace, a fixed pair of folders, and open it again. | business owner, dictated 22 Dec 2026 (accepted proposal) | Quick return to a working set. |
| WRF-R39 | The user can compare and sync two folders. A sync copies in one direction that the user chooses and shows the plan first; deletions go to the Trash, only after a confirmation (Q14). | business owner, dictated 22 Dec 2026 (accepted proposal) | Common dual pane task. |
| WRF-R40 | The user can rename many items at once (batch rename). | business owner, dictated 22 Dec 2026 (accepted proposal) | Wanted extra. |
| WRF-R41 | The user can browse a zip file like a folder. | business owner, dictated 22 Dec 2026 (accepted proposal) | Wanted extra. |
| WRF-R42 | Finder tags are shown and can be set. | business owner, dictated 22 Dec 2026 (accepted proposal) | Wanted extra. |
| WRF-R43 | The list can show the git status of files in a repository. | business owner, dictated 22 Dec 2026 (accepted proposal) | Barry works in repositories. |
| WRF-R44 | Places, terminal choice, panes, columns, shortcuts and thresholds are settings the user can change. | STD-03; business owner, dictated 22 Dec 2026 | Configuration over code. |
| WRF-R59 | Each pane can show its folder as icons, as a list or as columns. One control with the three views switches between them and shows which one is active. Each pane has its own view, and Werf remembers it per folder; it starts with the list (Q23). A folder with mostly images starts with the icons the first time (Q32). | business owner, dictated 23 Dec 2026 | Barry likes this control in ForkLift and Path Finder. |
| WRF-R60 | The user chooses which details are shown for files and folders, per pane and remembered per folder. The start is name, size, date modified and kind; date added, date created, tags and git status can be switched on (Q23). | business owner, dictated 23 Dec 2026 | Barry likes this option in ForkLift. |
| WRF-R61 | A row of toolbar buttons shows or hides each area of the window, and the second pane. Each button shows whether its area is on. The areas are: left the sidebar (WRF-R66), top the places (WRF-R07), bottom the split tabs (WRF-R63), right an extra preview. At the first start the sidebar and the second pane are on, and the top, bottom and right areas are off; the breadcrumbs (WRF-R62) and the one bar (WRF-R71) are always there. After that Werf remembers the last state (Q24, changed 23 Dec 2026 to a calmer start screen). | business owner, dictated 23 Dec 2026 | Barry likes these buttons in Path Finder. |
| WRF-R62 | Each pane shows the path of its folder as breadcrumbs, from the disk to the current folder, with the current folder highlighted. A click on a part of the path opens that folder. | business owner, dictated 23 Dec 2026 (the click is the usual meaning of breadcrumbs, added by Claude) | Barry likes this in Path Finder: it shows where you are and is a quick way up. |
| WRF-R63 | The lower part of the window can be split in two, side by side, each half with its own tabs. When it is first opened the terminal is on the left and the preview on the right. | business owner, dictated 23 Dec 2026 (accepted proposal) | Terminal and file are visible at the same time. |
| WRF-R64 | The icon view has a slider for the size of the thumbnails. | business owner, dictated 23 Dec 2026 (accepted proposal) | A folder of photos becomes a wall of large thumbnails. |
| WRF-R65 | The preview follows the selection, also when the user moves through the folder with the arrow keys. When the folder holds mostly images, it shows a filmstrip of thumbnails under the image. | business owner, dictated 23 Dec 2026 (accepted proposal) | Replaces a separate image browser. |
| WRF-R66 | Werf has a sidebar that follows Finder's favorites and recent items. It also shows devices, shared locations, cloud drives, tags and plugin sources (Q24). Werf picks up changes made in Finder's favorites and never changes Finder's list. If the list cannot be read, Werf keeps the last one it read, says so, and the user can add favorites in Werf. Recent items are the last 10 documents and the last 10 folders, a setting (Q26). | business owner, dictated 23 Dec 2026 (devices and shared locations from the screenshot) | The user keeps one list of favorites, in Finder. Finder's file has an undocumented format, so step 2 tests the reading first. |
| WRF-R67 | A right-click opens a menu. On the empty space of a folder: New Folder, New Text File, New Markdown File, Paste, Open in terminal, Get Info. On an item or a selection: Open, Open With, Quick Look, Rename, Duplicate, Cut, Copy, Paste, Copy Path, Zip, Tags, Add to Stack, Share, Get Info, Move to Trash, Delete Now (WRF-R27). A new file or folder gets a free name and is ready to rename at once. Plugins can add actions (Q27). | business owner, dictated 23 Dec 2026 | Expected of any file browser. |
| WRF-R68 | An Arrange button in the toolbar groups the items of a pane by kind, date, size or tag. It is off at the start (Q25). | business owner, dictated 23 Dec 2026 (accepted proposal) | Barry likes this toolbar row in Path Finder. |
| WRF-R69 | Werf has one built-in Info panel, a tab next to the preview, that follows the selection. It shows the size at the top, then dates, kind, path, tags and permissions. A section "All metadata" opens to everything macOS knows about the file, for example camera data of a photo, pages of a PDF or the download address. Each value can be copied. For a selection of several items it shows the total size. Get Info (WRF-R67) opens this panel (Q28). | business owner, dictated 23 Dec 2026 | Barry likes the Size panel in Path Finder and asked for all metadata; one panel is simpler than two. |
| WRF-R70 | Back and Forward buttons go through the folders visited before. Each pane tab has its own history, the buttons work on the active pane, and a button that cannot be used is grey. Shortcuts are Cmd-[ and Cmd-] by default, as in Finder (a setting). | business owner, dictated 23 Dec 2026 (history per tab and the shortcuts added by Claude) | Barry likes these buttons in Path Finder. |
| WRF-R71 | There is one bar for filter, folder and commands. Typing filters the active pane, `/` goes to a folder (WRF-R35), `>` runs a command (WRF-R33) and `?` asks in plain words (WRF-R78). It opens with Cmd-K or by typing in a pane, and shows over the files. | business owner, dictated 23 Dec 2026 (accepted proposal) | One place to learn instead of three. |
| WRF-R72 | Lenses: while the user holds a key or a lens button, the list shows one aspect: size as bars, age as fading, or git status with a word and a colour. Letting go brings the normal list back. | business owner, dictated 23 Dec 2026 (accepted proposal) | Information when needed, a quiet list the rest of the time. |
| WRF-R73 | Ghost files: before a file operation runs, its result is shown as transparent items in the target pane, with what is new and what is replaced. Enter runs it, Esc cancels it and nothing has changed. This is always so for compare and sync, batch rename and plans from Claude; for copy and move only when something is replaced or when there are more than 10 items (a setting). A smaller copy or move runs at once, with undo (Q29). | business owner, dictated 23 Dec 2026 (accepted proposal) | The user sees the result before it happens (STD-14). |
| WRF-R74 | The divider between the panes shows how the two folders differ, when they share at least three names: a mark for an item that is only on one side and a mark for an item that differs. A click on the first copies it across; a click on the second shows the replacement as a ghost file (WRF-R73). | business owner, dictated 23 Dec 2026 (accepted proposal) | Compare (WRF-R39) without a separate screen. |
| WRF-R75 | Items that changed since the folder was last open in Werf are lightly marked; the marks fade 10 seconds after the folder is opened. If more than half of the items changed, only the number is shown. An item that is changing now has a moving mark; the text "Claude is writing" is added only for changes in the folder of a running Claude tab in Werf (Q30). | business owner, dictated 23 Dec 2026 (accepted proposal) | The user sees what happened while away. |
| WRF-R76 | The stack (WRF-R24) looks like a boat at the bottom of the sidebar. Items are dropped on it, it lies deeper as the total size grows, and "Launch" opens the stack actions (WRF-R26). | business owner, dictated 23 Dec 2026 (accepted proposal) | Character, and the weight is visible at a glance. |
| WRF-R77 | A duck appears in an empty folder and next to the progress of a long copy, and nowhere else. It never blocks an action. | business owner, dictated 23 Dec 2026 (accepted proposal) | Character without clutter. |
| WRF-R78 | The user can ask for a file operation in plain words, for example "move all PDFs older than a year to Archive". Claude makes a plan, Werf shows it as ghost files (WRF-R73), and nothing happens until the user accepts. Only the request and the names, sizes, dates and kinds of the items in the folder go to Claude, never contents; the first time Werf shows what is sent and asks. A plan can move, copy, rename, make folders and move to the Trash, never "Delete now" (Q31). Built after WRF-R71 to WRF-R77. | business owner, dictated 23 Dec 2026 (accepted proposal) | Big clean-ups without risk. |
| WRF-R79 | The user chooses a theme: Harbour (the start theme, always dark), System (follows light or dark and the accent colour of macOS), Night shift or Drydock (Q33). A theme changes colours and the picture behind the sidebar, never the layout. The user can set an own picture for the sidebar; a layer over it keeps the text readable. | business owner, dictated 23 Dec 2026 (accepted proposal) | An attractive UI is a requirement (STD-02). |
| WRF-R80 | Rows are compact or comfortable, a setting; compact is the start. | business owner, dictated 23 Dec 2026 (accepted proposal) | Many files in view, or more space. |

## 5. Process steps (user flows)

| Id | Step | Actor | Requirements | Failure exits |
|---|---|---|---|---|
| FLOW.01 | User browses in two panes, switches the active pane, jumps to a place, to a part of the path or back and forward, and changes the view (icons, list or columns; which details are shown; how items are grouped; hidden files, git status, tags) | User | WRF-R01, WRF-R03, WRF-R04, WRF-R05, WRF-R07, WRF-R09, WRF-R10, WRF-R42, WRF-R43, WRF-R59, WRF-R60, WRF-R61, WRF-R62, WRF-R64, WRF-R66, WRF-R67, WRF-R68, WRF-R70, WRF-R72, WRF-R75, WRF-R77 | folder cannot be read (no access): the pane says so and keeps the old folder; Full Disk Access not granted or folder protected: a clear message with a button to the system setting, and Werf browses what is allowed (Q22); place no longer exists: the button shows it is missing |
| FLOW.02 | User collapses and restores the second pane, or shows and hides another area of the window | User | WRF-R02, WRF-R61, WRF-R63 | folder of the collapsed pane is gone on restore: the pane shows its nearest existing parent |
| FLOW.03 | User copies or moves items to the other pane (keys or drag and drop), resolves name clashes, and undoes | User | WRF-R05, WRF-R06, WRF-R30, WRF-R31, WRF-R32, WRF-R73, WRF-R77 | name clash: ask; disk full or no permission: the queue item stops and says why, nothing is lost; user cancels: nothing is changed |
| FLOW.04 | User previews a file | User, Quick Look | WRF-R11, WRF-R12, WRF-R18, WRF-R19, WRF-R65, WRF-R69 | no preview possible: the preview says so; file is online only and large: asks before downloading (above 10 MB, Q4) |
| FLOW.05 | User works in the terminal at the selected folder, or opens an external terminal | User, Embedded terminal, External terminal | WRF-R13, WRF-R14, WRF-R15, WRF-R16 | shell is busy: no cd is sent; Claude tab in another folder: shows the question; chosen external terminal not installed: Werf says so and offers another |
| FLOW.06 | User uses files on a cloud drive | User, Cloud drive apps | WRF-R17, WRF-R18, WRF-R19, WRF-R20, WRF-R21 | drive app not running or signed out: the location shows as unavailable; download fails: the file stays online only and the error is shown |
| FLOW.07 | User collects items on the stack and acts on them | User | WRF-R24, WRF-R25, WRF-R26, WRF-R76 | an item has been moved or deleted since: it is shown as missing and skipped; action fails for one item: the others go on and the failure is listed |
| FLOW.08 | User deletes items and empties the Trash | User | WRF-R27, WRF-R28, WRF-R32 | Trash not available for that volume: offers only "Delete now", with a confirmation that it cannot be undone (Q12); user declines the confirmation: nothing is deleted |
| FLOW.09 | User finds and goes by keyboard (palette, filter, go to folder) | User | WRF-R33, WRF-R34, WRF-R35, WRF-R36, WRF-R71 | no match: says so; typed folder does not exist: says so and stays |
| FLOW.10 | User opens tabs in a pane and saves or opens a workspace | User | WRF-R37, WRF-R38 | a folder of the workspace is gone: that pane opens at the nearest existing parent and says so |
| FLOW.11 | User compares and syncs two folders | User | WRF-R39, WRF-R30, WRF-R31, WRF-R73, WRF-R74 | differences cannot be read: says which; user cancels before the sync: nothing is changed |
| FLOW.12 | User renames in batch, browses a zip, or sets tags | User | WRF-R40, WRF-R41, WRF-R42, WRF-R73 | new names clash or are invalid: the rename is refused before anything changes; zip is damaged or protected: says so |
| FLOW.13 | User installs and uses a plugin | User, Plugin | WRF-R22, WRF-R23 | plugin fails: Werf keeps running and says which plugin failed; plugin not approved by the user: it does not run (Q3) |
| FLOW.14 | User changes settings (places, terminal, panes, columns, shortcuts) | User | WRF-R08, WRF-R44, WRF-R79, WRF-R80 | invalid value or shortcut clash: refused with the reason; a place that does not exist is kept and shown as missing |
| FLOW.15 | User asks for a file operation in plain words, sees the plan as ghost files, and accepts or cancels | User, Other programs | WRF-R71, WRF-R73, WRF-R78 | Claude not available or no network: Werf says so, everything else works; request not understood: Werf says so and changes nothing; user cancels: nothing is changed |

## 6. Quality targets

Dictated: WRF-R29. The others are the Personal App SAT's NFR catalogue; the SAT default is used and the dictation says nothing on them. Where the SAT default has no number, the number comes from an answered question. Marked n/a (Q11): interoperability, until plugins define a file format; availability, Werf is a local app without a service; portability, it targets one platform; menu bar popover performance, it has no popover.

| Id | Target | Source |
|---|---|---|
| WRF-R45 | On Barry's own Mac, in 95% of runs: launch to usable within 2 s, a folder of 10,000 items open within 1 s, and the first preview of a local file within 500 ms (Q5). Measured by measurement. | SAT default (performance) |
| WRF-R46 | Werf is designed for a folder of 20,000 items, a stack of 200 items and a queue of 2,000 file operations (Q6). Measured by load. | SAT default (capacity) |
| WRF-R47 | When idle with two panes open, CPU stays below 1% and memory below 300 MB (Q7). Long use: WRF-R29. Measured by measurement. | SAT default (resource use, NAT-12) |
| WRF-R48 | Werf's own data (settings, places, stack, workspaces) is kept as files in one folder, which Time Machine and the user's git or sync cover. Putting back a copy of the folder is a restore; a person tests it once (Q8). | SAT default (recovery) |
| WRF-R49 | Everything works without a network. Each network source (cloud drives) and each outside program (external terminal, git, Claude) has a fallback when it is missing (NAT-08). Measured by test. | SAT default (fault tolerance) |
| WRF-R50 | No item is ever lost: file operations are atomic where the file system allows, and an interrupted copy or move leaves the source intact. Changes made outside Werf while it runs are noticed and shown. Measured by test (NAT-06, NAT-07, STD-14). | SAT default (data integrity) |
| WRF-R51 | File dates and the queue's progress estimate, the only time based behaviour in Werf, are right after sleep, wake, restart, a time zone change and DST, within 1 second (NAT-09, Q9). Measured by test. | SAT default (time correctness) |
| WRF-R52 | The OWASP Top 10 are checked on the specifications and the build. Outside commands and files, and plugins, are treated as untrusted. Werf's state files are readable by the user only. Measured by review. | SAT default (security) |
| WRF-R53 | Nothing leaves the device by default. Data leaves only on the user's explicit action: "send to Claude" (shows what is sent), a request in plain words (WRF-R78), AirDrop, or an approved plugin. File names and contents are never logged (STD-07). Measured by review (Q10). | SAT default (privacy) |
| WRF-R54 | Compatibility is stated: minimum macOS version 27.0, local signing for personal use, Full Disk Access needed, and the programs Werf depends on (NAT-17, STD-08, STD-13). Checked by a person. | SAT default (compatibility) |
| WRF-R55 | The main tasks of the stories can be done without a manual, and errors say what to do. Checked by a person. | SAT default (usability), STD-02 |
| WRF-R56 | Every control has a VoiceOver label; system text size is respected where macOS offers it; light and dark mode work; nothing is shown by colour alone (NAT-13, STD-06). Measured by test. | SAT default (accessibility, channel macos) |
| WRF-R57 | Own test line coverage of the shared core is 80% or more, and the compiler's strict concurrency checks pass (NAT-03, STD-12). Measured by measurement. | SAT default (maintainability) |
| WRF-R58 | Werf keeps a log that the user can share when something goes wrong; it holds no file names or contents (STD-07, Q11). Checked by a person. | SAT default (operability), accepted 22 Dec 2026 |

## 7. Known limits

- Finder's open and save dialogs in other apps stay Finder's. Werf cannot replace them. (business owner, dictated 22 Dec 2026, accepted proposal)
- Werf needs Full Disk Access, so it cannot go in the App Store. (business owner, dictated 22 Dec 2026, accepted proposal; see STD-08)
- A time slider (a folder as it was on an earlier day) is not in this version: it needs backups or snapshots. An idea for much later. (business owner, 23 Dec 2026, accepted proposal)
- Warp cannot be built into Werf; Werf opens it at a folder instead (WRF-R16).
- Cloud storage without a Mac app is not mounted by the core (WRF-R22).

## 8. Open questions

In [QUESTIONS.md](QUESTIONS.md), ids Q1, Q2, ... Each with a proposed answer from the AI check; the business owner decides. All 33 are answered (Q6 and Q23 to Q33 on 23 Dec 2026, the others on 22 Dec 2026).
