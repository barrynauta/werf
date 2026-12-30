# Validation 02-r1: verified findings

Verifier: one fresh agent, 23 Dec 2026. Every finding checked against the text itself, with an own quote. Nothing decided: the questions at the end go to the approver.

Lenses: architecture, security, testability and consistency, in one file (REVIEW, 23 findings). Findings in: 23. Kept: 23, in 22 clusters (blocker 1, major 11, minor 10). Refuted: 0; parts that are not kept are named in the verdict. Merged: SEC-3 and SEC-4 into K7. ARC-4 is one finding with four parts; part (a) is solved by K2 and the rest is K5.

Checked for this: the public Claude Code pages on hooks, environment variables and plugin loading; the macOS manual pages for clonefile, renamex_np and setiopolicy_np; small tests with made-up files in a temporary folder.

**How to apply.** The text between « and » is exact; the marks are not part of it, and ⏎ stands for a line break. Apply from top to bottom, first "Corrections", then "Carry A14", then after his answers the lists under "After the answers". Some old texts exist only after an earlier edit. Files: Architecture = `02-architecture/ARCHITECTURE.md`, Requirements = `01-requirements/REQUIREMENTS.md`, Step 1 QUESTIONS = `01-requirements/QUESTIONS.md`, Step 2 QUESTIONS = `02-architecture/QUESTIONS.md`, DECISIONS = `DECISIONS.md`.

**Checked on a scratch copy.** The 98 edits without a question, in this order: every old text was found exactly once. check_files: 0 errors. check_ids: only the 86 COV-REQ errors and 18 COV-BP warnings that were there before and wait for step 3. The same with all three questions answered yes, and with a no to V1. All 14 diagrams of the architecture were drawn without an error, before and after a yes.

## Kept

| Cluster | Severity | Findings | Step and id | Verdict | Own quote | Proposed fix | Needs a choice |
|---|---|---|---|---|---|---|---|
| K1 | blocker | ARC-1 | 2, 6.2; 1, WRF-R50 | CONFIRMED. Tested again: after a change in a file one level deeper, the folder kept the same id, size, date and change time. **Not kept:** a fingerprint per file in the plan and journal, and the same check for undo and put back. Those only move a folder as a whole or put it in the Trash, so nothing is lost. Only the delete after a move to another disk is for good. | "check the source has not changed, only then delete the source" | edits 1 to 3 | no |
| K2 | major | SEC-1, and (a) of ARC-4 | 2, 5.5, 6.6, 4.5 | CONFIRMED in the text: the check of 6.4 sees only that the caller is WerfLink, and any program can start WerfLink with a made-up report. That macOS applies the rights of the caller is PLAUSIBLE; phase 0 tests it. Down from blocker: it needs a program of the user that means harm, and it touches phase 2, not phase 1. The copy is made by WerfLink before Claude goes on, so a late copy cannot exist any more. | "tool, path or command, session"; "A->>F: clone the file" | edits 4 to 9 | no |
| K3 | major | ARC-2 | 2, 6.2 | CONFIRMED, all five parts. | "old item to the Trash; final name; journal holds the place in the Trash"; "Temporary file, target name free, old item not moved" | edits 10 to 14 | no |
| K4 | major | ARC-3 | 2, 6.2 | CONFIRMED. | "one step per item inside; folders themselves are never replaced" | edits 15 to 16 | no |
| K5 | major | ARC-4 (b), (c), (d) | 2, 5.5, 6.6 | CONFIRMED with the public hooks page: the hook before a tool runs whether or not a permission is needed; a failed tool has its own hook; after a refusal by the user neither of the two "after" hooks runs. **Not kept:** taking the copy again after the yes, because no hook runs at that moment (it becomes a known limit); and comparing the change time, because a changed file with the same size and the same date is rare. | "before and after a tool, for file edits and commands; notification; stop; session start and end" | edits 17 to 20 | for the folder copy itself: V1 |
| K6 | major | SEC-2 | 2, 5.3, 6.6, 6.8, 6.11; 1, WRF-R84 | CONFIRMED. **Not kept:** following every file id an item has had. An item that was renamed and then saved by another program is rare, and its copy goes after 7 days; it is now a known limit. | "7 days and 1 GB (WRF-R84)"; "removes a folder clone that is in use" | edits 21 to 26 | for part (b): V2 |
| K7 | minor | SEC-3, SEC-4 | 2, 6.5, 5.3 | CONFIRMED in the text. That a press through the accessibility interface can be told apart is PLAUSIBLE; phase 0 tests it. Both down from major: a program that can press buttons or edit these files already has the user's rights, and 6.5 and 9.1 say that this is a barrier and not a lock. One check and one small file close both. The price: these few settings cannot be switched on through screen sharing. **Not kept:** the list of secret files as a guarded value, because hidden files stay out anyway. | "Werf refuses a marked Enter and a marked click on "Run""; "content permissions, first question answered, connection on or off" | edits 27 to 30 | no |
| K8 | major | SEC-5 | 2, 6.1, 4.9 FLOW.12, 6.10 | CONFIRMED. One rule in the core is enough. | "a relative path that leaves the folder"; "copying out is an `extract` step" | edits 31 to 33 | no |
| K9 | major | TST-1 | 2, 5.3, 5.8 | CONFIRMED. | "It refuses every path outside `--root`, so it can never touch real files"; "A launch argument names another folder, for tests." | edits 34 to 36 | no |
| K10 | major | ARC-5 | 2, 6.6; 1, WRF-R84 | CONFIRMED. | "This is promised for what Claude does through Werf or with its own file editing." | edits 37 to 39 | no |
| K11 | major | ARC-6 | 2, 6.2, 4.10; 1, WRF-R31, WRF-R39, WRF-R78 | CONFIRMED. For putting back it is already decided (WRF-R84). For a sync and for plans from Claude the text is open. | "On a volume without a Trash nothing is deleted or replaced, and Werf lists what it left." | edits 40 to 41 | for sync and plans from Claude: V3 |
| K12 | major | SEC-6 | 2, 5.5, 6.7; 1, WRF-R89 | CONFIRMED with the public hooks page: the permission hook runs at once, the notification only after the question "has waited about six seconds", and in a terminal every key press delays it. What a paste does in an open question is not tested. | "only when the state is `working` or `waiting` without an open question" | edits 42 to 44 | no |
| K13 | major | ARC-7 | 2, 6.4, 3.1, 6.7; 1, WRF-R82 | CONFIRMED with the public page on environment variables: a connection program "retains the ID it was spawned with", and hooks get the new one after `/clear`. The words of WRF-R82 become clearer: the yes stays after `/clear`. That the session file shows the new id is PLAUSIBLE; phase 0 tests it. | "it must agree with `hello`"; "ends with either one" | edits 45 to 50 | no |
| K14 | minor | ARC-8 | 2, 3.2, 4.10, 6.11 | CONFIRMED. The simplest answer to a clash during a run: skipped and listed. | "running --> paused: user"; "a copy that needs a choice brings the dialog back" | edits 51 to 53 | no |
| K15 | minor | ARC-9 | 2, 5.1, 6.2 | CONFIRMED. A notice after the run instead of a warning before it: a small move has no ghost files to show it in. | "compare size and source fingerprint" | edits 54 to 56 | no |
| K16 | minor | SEC-7 | 2, 4.9 FLOW.08, 5.1 | CONFIRMED. | ""Delete now" and "Empty" after their own confirmation" | edits 57 to 58 | no |
| K17 | minor | ARC-10 | 2, 5.7; 1, WRF-R19 | PLAUSIBLE. The macOS manual page for setiopolicy_np names the setting and says that new processes inherit it. That git causes downloads is not tested; phase 0 does. | "Reading contents, thumbnails and compare never download" | edits 59 to 60 | no |
| K18 | minor | CON-1 | 2, 4.9 FLOW.07, 6.6, 6.10 | CONFIRMED. | "Stack checks each path, then a plan, or macOS Share and AirDrop" | edits 61 to 63 | no |
| K19 | minor | ARC-11 | 2, 5.3 | CONFIRMED. | "Entries merge by id." | edit 64 | no |
| K20 | minor | TST-2 | 2, 5.8, 7, 8.1 | CONFIRMED. | "stop at every step between two calls"; "and the quality targets WRF-R45 to WRF-R58" | edits 65 to 67 | no |
| K21 | minor | TST-3 | 2, 6.8, 5.7, 7; 1, WRF-R86 | CONFIRMED. Tried with a made-up web page and a local test server: the thumbnail made no connection. The full preview is not tested, and the thumbnail of a made-up mail did not finish. `mdutil -s` tells per disk if Spotlight looks there; for one folder nothing can tell, so WRF-R86 promises it per disk. | "network connections of Werf itself"; "Werf says where Spotlight does not look" | edits 68 to 73 | no |
| K22 | minor | CON-2 | 2, status; 1, status, FLOW.03, V3 | CONFIRMED. The label "All proposed" in section 8 stays: the architect approves the AD decisions with this step. | "A1 to A12; the text follows the proposed answers until they are decided"; "ADR-002 (proposed)" | edits 74 to 78 | no |

Verdicts: CONFIRMED (checked in the source, own quote given), PLAUSIBLE (consistent with the source, not settled by it).

## Corrections (K1 to K22, no choice needed)

1. K1, Architecture, 6.2, Move to another disk: replace «copy as above, flush to disk, check the source has not changed, only then delete the source» by «copy as above and flush to disk. While it copies, Werf remembers the fingerprint of every file, also inside a folder. Then it reads the source again and deletes only files that were copied and are unchanged, one by one, and a folder only when it is empty. What is new or changed stays, and the item ends as `failed` with the reason».
2. K1, Architecture, 3.1, Fingerprint: replace «volume id, file id, size, modification date» by «volume id, file id, size, modification date. Of a folder it does not show a change deeper inside (6.2)».
3. K1, Architecture, 5.1: replace «names with line breaks, links, and a stop between any two calls.» by «names with line breaks, links, a file that is saved inside a folder while that folder moves to another disk, and a stop between any two calls.».
4. K2, Architecture, 5.5: replace «| `before` | WerfLink as a hook | session id, folder, tool, path or command | `ready`; WerfLink waits 2 seconds at most |» by «| `before` | WerfLink as a hook | session id, folder, tool, path or command | what to copy and under which version id, or nothing |⏎| `copied` | WerfLink as a hook | version id, complete or not | none |».
5. K2, Architecture, 5.5: replace «They never block Claude: when Werf is absent, slow or broken, WerfLink ends normally.» by «They never block Claude: when Werf is absent, slow or broken, WerfLink ends normally.⏎⏎WerfLink makes the copy before a change itself, into `versions/`, with the rights of the program that started it. Werf only says what to copy and keeps the list. So no program gets a copy of a file that it could not read itself. All this takes 2 seconds at most: a copy that is not complete by then is removed, and the item is `listedOnly`.».
6. K2, Architecture, 4.5, diagram: replace «  L->>A: tool, path or command, session⏎  alt file edit⏎    A->>F: clone the file⏎  else command⏎    A->>F: clone the session folder, within the limits⏎  end⏎  A-->>L: ready» by «  L->>A: tool, path or command, session⏎  A-->>L: what to copy⏎  alt file edit⏎    L->>F: copy the file⏎  else command⏎    L->>F: copy the session folder, within the limits⏎  end⏎  L->>A: copied, or not complete».
7. K2, Architecture, 6.6: replace «a clone from just before (a copy when it is on another disk), up to 100 MB» by «a copy from just before, made by WerfLink (5.5): a clone on the same disk, else a plain copy, up to 100 MB».
8. K2, Architecture, 6.10: replace «| A program presses Enter | 6.5 |» by «| A program presses Enter | 6.5 |⏎| A program reports a made-up change, to get a copy of a file that it may not read | WerfLink copies with the rights of that program (5.5) |».
9. K2, Architecture, 9.2: replace «| Favorites read by the app instead of a terminal | S1 |» by «| A made-up hook report names a file in a protected place, sent by a program without Full Disk Access: no copy is made | 5.5 | Werf keeps no copies from places that macOS protects |⏎| Favorites read by the app instead of a terminal | S1 |».
10. K3, Architecture, 6.2, Replace with a Trash: replace «copy to the temporary name; old item to the Trash; final name; journal holds the place in the Trash» by «copy to the temporary name and flush to disk; check that the item in the target is still the one the user saw; old item to the Trash; a journal line with its place there; final name».
11. K3, Architecture, 6.2, Replace without a Trash: replace «copy to the temporary name; old item to a second temporary name; final name; delete the old one. The warning came before (V1) |» by «copy to the temporary name and flush to disk; the same check; old item to a second temporary name; final name; delete the old one. The warning came before (V1) |⏎| Move on the same disk that replaces | the same check; old item to the Trash or to a second temporary name; one rename of the source; delete the old one when there is no Trash |».
12. K3, Architecture, 6.2, recovery: replace «Temporary file, target name free, old item not moved» by «Temporary file, and there is no old item or it is still in its place».
13. K3, Architecture, 6.2, recovery: replace «gives the final name; if that fails, puts the old item back |» by «gives the final name; if that fails, puts the old item back. When the journal does not name its place in the Trash yet, Werf finds it there by file id |⏎| No temporary file, source still there, target name free, old item in the Trash or under its second temporary name | puts the old item back |⏎| Final name in place, old item still under its second temporary name | deletes the old item, as the user chose |».
14. K3, Architecture, 3.1, Step: replace «kind, source, target, fingerprint, clash, choice» by «kind, source, target, fingerprint of the source and, at a clash, of the item in the target; clash, choice».
15. K4, Architecture, 6.2, Merge two folders: replace «one step per item inside; folders themselves are never replaced» by «one step per item inside; folders themselves are never replaced. The planner reads both trees first, so every clash inside is in the plan before Enter. When the merge is a move, a source folder is removed only when it is empty; otherwise it stays and is listed. Undo makes removed folders again».
16. K4, Architecture, 5.1: replace «while that folder moves to another disk, and a stop between any two calls.» by «while that folder moves to another disk, a merge by move with skipped items, and a stop between any two calls.».
17. K5, Architecture, 5.5: replace «Hooks used: before and after a tool, for file edits and commands; notification; stop; session start and end.» by «Hooks used: before a tool, after a tool and after a failed tool, for file edits and commands; before a tool that asks the user something; permission request; notification; stop, stop after an error, and interrupt; session start and end. Claude Code starts WerfLink directly, without a shell (the `args` form).».
18. K5, Architecture, 6.6: replace «| No file event in the folder during the command | the clone is thrown away without comparing |» by «| No file event in the folder during the command, after macOS has handed over the events that still wait | the clone is thrown away without comparing |⏎| No report after the tool, for example when the user refused the permission | at the end of the turn or session Werf compares, keeps the copy when something changed and removes it when not |».
19. K5, Architecture, 9.1: replace «- The connection reads Claude Code's process, signature and files.» by «- The copy before a change is made before Claude Code asks for permission. What the user changes while that question is open can show as a change of the session. Putting back shows ghost files first, and the version that is replaced goes to the Trash.⏎- The connection reads Claude Code's process, signature and files.».
20. K5, Architecture, 9.2: replace «| Folder clone with one session that edits, one that runs `rm`, `mv`, `sed -i`, and two in one folder |» by «| Folder clone with one session that edits, one that runs `rm`, `mv`, `sed -i`, a command that fails halfway, a refused permission, an interrupt, and two sessions in one folder |».
21. K6, Architecture, 5.3, state folder: replace «| `link.sock` | the local socket | while Werf runs |» by «| `preview/` | items unpacked from a zip for a preview | emptied at start and at quit |⏎| `link.sock` | the local socket | while Werf runs |⏎⏎At every start, before the window can be used, Werf removes from `versions/` every copy that `changes.jsonl` does not name and everything past its age, and empties `preview/`. While it runs, it checks the ages once an hour.».
22. K6, Architecture, 6.8: replace «Zip entries are unpacked to a temporary folder for the preview, up to 100 MB;» by «Zip entries are unpacked to `preview/` (5.3) for the preview, up to 100 MB;».
23. K6, Architecture, 6.6: replace «A final delete in Werf also removes the versions of that item, found by path and by file id.» by «A final delete in Werf also removes the versions of that item and of everything below a deleted folder, found by path and by file id.».
24. K6, Architecture, 9.1: replace «Emptying the Trash in Finder does not remove Werf's earlier versions; the 7 days do.» by «Emptying the Trash in Finder does not remove Werf's earlier versions, and neither does a final delete of an item that was renamed and then saved by another program; the 7 days do.».
25. K6, Architecture, 6.11, Quit, nothing runs: replace «saves the window state, closes the journal, removes the socket, ends» by «saves the window state, closes the journal, removes copies that are in use and the socket, ends».
26. K6, Architecture, 6.11, Quit now: replace «removes a folder clone that is in use» by «removes copies that are in use».
27. K7, Architecture, 6.5: replace «For a plan of origin `session`, Werf refuses a marked Enter and a marked click on "Run", and says why (A4). A setting, off at the start, allows it for screen sharing.» by «For a plan of origin `session`, Werf accepts only a real key press or click without that mark. A marked one, or a press on "Run" with no key or click behind it, as an access tool does, is refused, and Werf says why (A4). A setting, off at the start, allows both for screen sharing and access tools. The same check guards the yes to a session, the yes to contents, and the settings that widen access: this setting itself, the connection, and Werf's access for terminal programs. So these are switched on at the Mac itself, not through screen sharing.⏎⏎These values are in files that another program can edit (5.3). Werf keeps in its state folder what the user last chose. When a file gives more access than that, also after a restore, Werf keeps the safe value and asks once. A change to the safe side counts at once.».
28. K7, Architecture, 5.3, state folder: replace «| `sessions.json` | sessions seen, with end time | 24 hours after the end |» by «| `sessions.json` | sessions seen, with end time | 24 hours after the end |⏎| `access.json` | what the user last chose for the values of 6.5 | always |».
29. K7, Architecture, 6.10: replace «| A program presses Enter | 6.5 |» by «| A program presses Enter, or "Run" through the accessibility interface | 6.5 |⏎| A session edits Werf's settings or permissions file | the safe value stays and Werf asks once (6.5); see also 9.1 |».
30. K7, Architecture, 9.2: replace «Does an Enter sent by a program carry its mark, also from screen sharing» by «Does an Enter sent by a program carry its mark, also from screen sharing; can a press through the accessibility interface be told apart».
31. K8, Architecture, 6.1: replace «a copy may, and the ghost files or the progress say how much.» by «a copy may, and the ghost files or the progress say how much.⏎6. Before any check the core resolves links in the folder of the source and of the target, and takes the names as the disk spells them. Refusals, limits and the mark "leaves the Mac" count for that real place, and the ghost files show it. Just before each item the queue checks that the target folder is still the same one.».
32. K8, Architecture, 4.9, FLOW.12: replace «copying out is an `extract` step;» by «copying out is an `extract` step, which refuses absolute paths, `..` and links that point out of the target folder;».
33. K8, Architecture, 6.10: replace «| links are not followed in listing for Claude, compare, sizes and folder copies |» by «| links are not followed in listing for Claude, compare, sizes and folder copies; for a source or target the real place is checked and shown (6.1, rule 6) |⏎| A zip holds a path or a link that points out of it | refused, for the preview and for copying out |».
34. K9, Architecture, 5.3: replace «A launch argument names another folder, for tests.» by «A launch argument names a test folder; the data folder, the state folder, the socket and the Trash are then all inside it.».
35. K9, Architecture, 5.3, state folder: replace «rights 0700, excluded from Time Machine.» by «rights 0700, excluded from Time Machine. Werf holds a lock on this folder, so only one Werf uses it at a time: a second one brings the first to the front and ends. Recovery (6.2) runs only with the lock.».
36. K9, Architecture, 5.8: replace «so it can never touch real files (STD-10).» by «so it can never touch real files (STD-10). Its Trash is a folder inside `--root` too, and `emptyTrash` works only there. The real Trash is tried by hand in phase 0 (9.2).».
37. K10, Architecture, 6.6: replace «| Case | What Werf keeps |⏎|---|---|» by «| Case | What Werf keeps |⏎|---|---|⏎| A plan from a session ran in Werf | no extra copy. When the run ends, its moves, renames, new folders and items that went to the Trash are added to the list as `reported`, with old and new place. Putting back uses these, also after a restart. When the Trash was emptied, the item is only listed |».
38. K10, Architecture, 3.1, Change: replace «session, path, kind, certainty (`reported`, `probably`), version id, state» by «session, path, old place, kind, certainty (`reported`, `probably`), version id or place in the Trash, state».
39. K10, Architecture, 3.2, diagram Change: replace «[*] --> kept: earlier version kept, or item was created» by «[*] --> kept: earlier version kept, or item was created, moved or put in the Trash».
40. K11, Architecture, 6.2, Replace without a Trash: replace «The warning came before (V1) |» by «The warning came before (V1). Putting back never replaces here (WRF-R84) |».
41. K11, Architecture, 4.10, noTrash: replace «plans: nothing deleted, list of what stayed» by «plans: nothing deleted, and by putting back also nothing replaced, with a list of what stayed».
42. K12, Architecture, 5.5: replace «**What is added to Claude Code.**» by «A question counts as open from the permission request, or from the call of a tool that asks the user something. It closes when that tool ends, or when the turn ends or is interrupted. The notification comes about 6 seconds later or not at all, so it only covers questions that have no hook of their own.⏎⏎**What is added to Claude Code.**».
43. K12, Architecture, 6.7, Dropped paths: replace «pasted as text without a line end, only when the state is `working` or `waiting` without an open question; else copied.» by «sent as a marked paste (bracketed paste) without a line end, only when the state is `working` or `waiting` without an open question; else, also when the state is not certain, copied.».
44. K12, Architecture, 9.2: replace «SwiftTerm: Claude Code's screen, paste, VoiceOver, memory» by «SwiftTerm: Claude Code's screen, paste, also while a question is open, VoiceOver, memory».
45. K13, Architecture, 6.4: replace «the process id leads to its session file; it must agree with `hello`» by «the process id leads to its session file or, when newer, to the last hook report of that process. The id in `hello` is only a hint: it stays the old one after `/clear`».
46. K13, Architecture, 6.4: replace «The yes belongs to the session id and the process together, and ends with either one.» by «The yes belongs to the running Claude Code, its process id with start time, and ends with it. A new conversation with `/clear` does not end it.».
47. K13, Architecture, 3.1, Claude session: replace «session id with process id and start time» by «process id with start time; its session id can change while it runs».
48. K13, Architecture, 6.7, Claude tab: replace «with a session id that Werf chose, so that "continue" after a restart can resume it» by «with a session id that Werf chose. Werf notes the new id after `/clear`, so that "continue" after a restart resumes the latest conversation».
49. K13, Architecture, 9.2: replace «Two sessions and a script connect; the chain of processes of 6.4» by «Two sessions and a script connect; the chain of processes of 6.4, also after `/clear`, `/resume` and `--continue`».
50. K13, Requirements, WRF-R82: replace «The yes lasts as long as that session.» by «The yes lasts as long as that session runs, also after `/clear`.».
51. K14, Architecture, 3.2, diagram Run: replace «running --> paused: user» by «running --> paused: user, or the disk is full».
52. K14, Architecture, 4.10, nameClash: replace «a rename is refused and the old name stays |» by «a rename is refused and the old name stays; a name that is taken while a run goes on: item `skipped` and listed |».
53. K14, Architecture, 6.11: replace «takes no new work, ends when the queue is empty; a copy that needs a choice brings the dialog back» by «takes no new work, lets a paused run go on, ends when the queue is empty; a run that pauses on a full disk brings the dialog back».
54. K15, Architecture, 5.1, copy: replace «| `copy(source, toTemporaryIn: folder)` with progress |» by «| `copy(source, toTemporaryIn: folder)` with progress; keeps dates, tags, extra attributes and rights as far as the target disk can, and reports what it could not keep |».
55. K15, Architecture, 6.2: replace «Changes are made through macOS file coordination (NAT-06)» by «When the target disk could not keep tags or other attributes of an item, the notice at the end of the run says so. Changes are made through macOS file coordination (NAT-06)».
56. K15, Architecture, 5.1: replace «a merge by move with skipped items, and a stop between any two calls.» by «a merge by move with skipped items, what a copy keeps, and a stop between any two calls.».
57. K16, Architecture, 4.9, FLOW.08: replace «"Delete now" and "Empty" after their own confirmation» by «"Delete now" and "Empty" after their own confirmation. "Empty" deletes only the items that were counted for it, checked by fingerprint; what came later stays».
58. K16, Architecture, 5.1: replace «| `trash(path)` gives the place in the Trash | `noTrash`, `noAccess` | yes |» by «| `trash(path)` gives the place in the Trash | `noTrash`, `noAccess` | yes |⏎| `listTrash(volume)` gives its items with size and fingerprint | `noTrash`, `noAccess` | no, a snapshot |».
59. K17, Architecture, 5.7, git: replace «only when the column or lens is on; 10 s» by «only when the column or lens is on; 10 s. WerfLink starts it with the download of online only files switched off, a macOS setting per process».
60. K17, Architecture, 9.2: replace «| pCloud | S4 | an ordinary location |» by «| git status in a cloud folder with online only files: nothing downloads | 5.7 | git is not asked in cloud drives |⏎| pCloud | S4 | an ordinary location |».
61. K18, Architecture, 4.9, FLOW.07: replace «Stack checks each path, then a plan, or macOS Share and AirDrop» by «Stack checks each path; items that Claude added are named and can be left out (WRF-R26); then a plan, or macOS Share and AirDrop».
62. K18, Architecture, 6.10: replace «| A repository's settings make git run a program |» by «| A session puts a private file on the stack between the user's own items | it is named before every stack action, and the user can leave it out (WRF-R26) |⏎| A repository's settings make git run a program |».
63. K18, Architecture, 6.6: replace «This works for "Delete now" and "Empty" in Werf, not for Finder.» by «This works for "Delete now" and "Empty" in Werf, not for Finder.⏎⏎The changes view shows the differences of a text file line by line. The core works them out for files up to 1 MB; a larger file is listed without them.».
64. K19, Architecture, 5.3: replace «Entries merge by id.» by «Entries merge by id. An entry that is missing from a valid file that changed outside is removed, unless Werf changed it after its last save.».
65. K20, Architecture, 5.8: replace «[--stop-after <call>]` | runs it; the option kills the process at that point |» by «[--stop-after <call or bytes>]` | runs it; the option kills the process after that call, or after that many bytes inside a copy |».
66. K20, Architecture, 7, data integrity: replace «stop at every step between two calls, for copy,» by «stop at every step between two calls and halfway through a file, for copy,».
67. K20, Architecture, 8.1, phase 1: replace «and the quality targets WRF-R45 to WRF-R58 |» by «and the quality targets WRF-R45 to WRF-R58 for the parts built so far; each later phase meets them for its own parts |».
68. K21, Architecture, 6.8: replace «so a preview sends nothing (WRF-R53).» by «so a preview sends nothing (WRF-R53). Whether Quick Look loads things from the web for a web page or a mail is tested first (9.2).».
69. K21, Architecture, 7, privacy: replace «network connections of Werf itself» by «network connections of Werf and of the macOS processes that draw its previews».
70. K21, Architecture, 5.7, Finding files: replace «never as a piece of query language (D7)» by «never as a piece of query language (D7). Whether a disk is indexed is asked per disk (`mdutil -s`); a folder that the user keeps out of Spotlight looks the same as "nothing found"».
71. K21, Architecture, 9.2: replace «| Warp, Terminal and iTerm open a folder when macOS asks them |» by «| Quick Look preview of a web page and a mail that point to a local test server: no connection (a thumbnail of such a page made none on 23 Dec 2026) | 6.8 | such files are shown as text |⏎| Warp, Terminal and iTerm open a folder when macOS asks them |».
72. K21, Requirements, WRF-R86: replace «Werf says where Spotlight does not look, such as a disk that it does not index;» by «Werf says when Spotlight does not index the disk;».
73. K21, Requirements, FLOW.09: replace «folder is not in Spotlight's index:» by «the disk is not in Spotlight's index:».
74. K22, Architecture, Status: replace «Open points are in [QUESTIONS.md](QUESTIONS.md), A1 to A12; the text follows the proposed answers until they are decided.» by «The answers to A1 to A13 in [QUESTIONS.md](QUESTIONS.md) are worked in.».
75. K22, Architecture, Traces to: replace «decisions D1 to D5, ADR-001 (accepted), ADR-002 (proposed).» by «decisions D1 to D8, ADR-001 and ADR-002 (accepted).».
76. K22, Requirements, Status: replace «and the decisions D1 to D5, are worked in» by «and the decisions D1 to D8, are worked in».
77. K22, Requirements, FLOW.03: replace «user cancels or quits during the run:» by «user cancels during the run, or quits and picks "quit now":».
78. K22, Step 1 QUESTIONS, V3, column Approver: replace «which is true only before the start. | l1 | WRF-R30, WRF-R50, FLOW.03, FLOW.11 | 23 Dec 2026: accepted as proposed by the business owner. |» by «which is true only before the start. | l1 | WRF-R30, WRF-R50, FLOW.03, FLOW.11 | 23 Dec 2026: accepted as proposed by the business owner. 23 Dec 2026: what happens at quit is now in A13 (D8). |».

## Carry A14

Accepted by the owner on 23 Dec 2026. One thing the answer leaves open is filled in here in the simplest way: "Ask Claude" after a search finds files, and a request to change files starts with `?` (edit on WRF-R71). Otherwise Werf could not know whether only the sentence may go, or also the names of the open folder. The first rows also touch texts of K21 and K22.

1. Requirements, WRF-R86: replace «Nothing is sent. Werf says» by «This sends nothing. Werf says».
2. Requirements, WRF-R86: replace «When nothing is found, the bar offers "Ask Claude" (D3).» by «When nothing is found, the bar offers "Ask Claude" (D3), for example for "the contract with the notice period". When the user picks it, Claude turns the sentence into a few Spotlight searches, and Werf runs them on this Mac. Only the sentence goes to Claude: no file names, no contents, and not what is found (A14).».
3. Requirements, WRF-R86, Source: replace «| business owner, 23 Dec 2026 (D3, D7) |» by «| business owner, 23 Dec 2026 (D3, D7, D9) |».
4. Requirements, WRF-R71: replace «nothing is sent before the user presses Enter on it (D3).» by «nothing is sent before the user presses Enter on it (D3). It looks for files (WRF-R86); a request to change files starts with `?`.».
5. Requirements, WRF-R78: replace «Claude can only answer with a plan or a text:» by «Claude can only answer with a plan or a text, and for WRF-R86 with search terms:».
6. Requirements, WRF-R53: replace «a request in plain words or a recipe (WRF-R78, WRF-R87),» by «a request in plain words or a recipe (WRF-R78, WRF-R87), a search with "Ask Claude" (only the sentence, WRF-R86),».
7. Requirements, FLOW.09: replace «the disk is not in Spotlight's index: says so and offers "Ask Claude";» by «the disk is not in Spotlight's index: says so;».
8. Requirements, FLOW.09: replace «Spotlight is off or does not answer: says so, and the rest of the one bar works» by «Spotlight is off or does not answer: says so, and the rest of the one bar works; Claude is not available, or its searches find nothing: says so».
9. Requirements, Status: replace «changed by D7 and D8 on the same day, which waits for approval.» by «changed by D7, D8 and D9 on the same day, which waits for approval.».
10. Requirements, Status: replace «and the decisions D1 to D8, are worked in» by «and the decisions D1 to D9, are worked in».
11. Architecture, Status: replace «The answers to A1 to A13 in» by «The answers to A1 to A14 in».
12. Architecture, Traces to: replace «decisions D1 to D8,» by «decisions D1 to D9,».
13. Architecture, 4.9, FLOW.09: replace «commands from one list; files from Spotlight |» by «commands from one list; files from Spotlight, and after "Ask Claude" with the searches of 5.6 |».
14. Architecture, 4.10: replace «| `noMatch`, `notIndexed` | FLOW.09 | said, with "Ask Claude" offered |» by «| `noMatch`, `notIndexed` | FLOW.09 | said; at `noMatch` "Ask Claude" is offered |».
15. Architecture, 5.6: replace «So a trick in a file name cannot reach a place that the user did not name.» by «So a trick in a file name cannot reach a place that the user did not name.⏎⏎**A vague search (A14).** When the user picks "Ask Claude" for a search, only the sentence and today's date are sent, and the line in the bar says so. The answer is `{"result": "searches", "searches": [...]}` with 1 to 5 searches, each with words, a part of a name, a kind or a period, or it is `cannot`. Werf checks it against the schema and runs the searches as in 5.7, in the open folder or on the whole Mac as the user had chosen. What is found is not sent to Claude.».
16. Architecture, 8.1, phase 5: replace «| 5 Plain words | requests, recipes | WRF-R78, WRF-R87 |» by «| 5 Plain words | requests, recipes, "Ask Claude" for a vague search | WRF-R78, WRF-R87, the last part of WRF-R86 |».
17. Architecture, 10: replace «| WRF-R86 | 5.7, AD-19 |» by «| WRF-R86 | 5.6, 5.7, AD-19 |».
18. Step 2 QUESTIONS, first line: replace «A1 to A13 are accepted (23 Dec 2026); A14 is open.» by «A1 to A14 are accepted (23 Dec 2026).».
19. Step 2 QUESTIONS, A14, column Approver: replace «| WRF-R86, WRF-R78, WRF-R53, FLOW.09 | |» by «| WRF-R86, WRF-R78, WRF-R53, FLOW.09 | 23 Dec 2026: accepted as proposed by the business owner. |».
20. DECISIONS, new row D9, after D8: replace «| steps 1 and 2 (23 Dec 2026); steps 3 and 4 when written |» by «| steps 1 and 2 (23 Dec 2026); steps 3 and 4 when written |⏎| D9 | 2026-12-23 | chat: answer to A14 | For a vague search the user can pick "Ask Claude": Claude turns the sentence into a few Spotlight searches and Werf runs them on this Mac. Only the sentence goes to Claude. | Barry | WRF-R53, WRF-R71, WRF-R78, WRF-R86 and FLOW.09 | 1, 2, 3, 4 | steps 1 and 2 (23 Dec 2026); steps 3 and 4 when written |».

The counts and the status in README-steps.md and the journal are for the writer.

## Advice: drop the folder copy before a command (A1)

This protection costs more than it gives.

- It runs before every command, also harmless ones such as a search or a test. On this fast Mac, with 20,000 small files, copying took 0.13 s, comparing 0.16 s and removing 0.63 s: about 0.9 s of work per command.
- It copies private files each time, and most of the hard cases in ARC-4 and SEC-2 come from it.
- It does not help where the risk is largest: folders above 20,000 items, the home folder, cloud drives and other disks.
- Apple's manual says that cloning folders this way is "strongly discouraged".
- What Claude changes with its own file editing stays protected without it. That is a small copy of one file.

The simpler design is V1 below. The other protections are kept in their smallest form.

## Questions for the approver

The ids V1 to V3 start again in this round. In step 1, V1 to V12 are other questions, so cite these as "02-r1 V1".

| # | Finding | Proposed answer | Why | Level | Affects | Approver |
|---|---|---|---|---|---|---|
| V1 | Before every command of a Claude session, Werf now copies the whole folder of that session (A1). This is slow in large folders and makes many copies of private files. Do we drop it? (K5: ARC-4; K6: SEC-2) | Yes. Werf keeps a copy only before Claude edits a file with its own tools. What a command changes is listed, but Werf cannot put it back. This takes back your yes to A1. | Most of the difficult cases come from this one part. What you lose: a file that Claude deletes with a command such as `rm` can only come back from Time Machine or git. A no keeps that help in folders up to 20,000 items; it costs about a second of work at every command in a large folder, and a copy of private files each time. | l1 | WRF-R84, FLOW.18, AD-11, A1 | 23 Dec 2026: no, the copy stays, as a setting that can be switched off (business owner). |
| V2 | Werf keeps earlier versions for 7 days. When Werf stays closed for weeks, nothing removes them. Is it good enough that they go at the next start? (K6: SEC-2) | Yes. The 7 days count while Werf runs, and old copies are removed first thing at the next start. | The simplest way, and only you can read the copies. A no costs a small extra job that macOS starts every day, also when you do not use Werf. | l1 | WRF-R84 | 23 Dec 2026: accepted as proposed by the business owner. |
| V3 | On a disk without a Trash, a replaced file is gone for good. May a sync that you start, or a plan from Claude, still replace files there? (K11: ARC-6) | A sync: yes, after the warning that it cannot be undone. A plan from Claude: no, the file stays and is listed. | Without replacing, a sync to such a disk could never update a file. With Claude, a mistake could not be repaired. A no for the sync means that it only adds new files there. | l1 | WRF-R31, WRF-R39, WRF-R78, FLOW.11, FLOW.15 | 23 Dec 2026: accepted as proposed by the business owner. |

## After the answers

Only for the answer named; another answer needs another text. V1 first, then V2, then V3.

### V1, after a yes

1. Requirements, WRF-R84: replace «Inside the folder of the session it can often be put back, because Werf copies that folder just before the command and keeps only what the command changed or deleted; not for the home folder, a cloud drive, another disk or a folder above 20,000 items (A1).» by «Werf makes no copy before a command, so it cannot put that back.».
2. Architecture, 4.5, diagram: replace «  alt file edit⏎    L->>F: copy the file⏎  else command⏎    L->>F: copy the session folder, within the limits⏎  end» by «  opt file edit⏎    L->>F: copy the file⏎  end».
3. Architecture, 4.5, diagram: replace «A->>F: compare, keep only what changed» by «A->>F: edit, compare with the copy. Command, list what the file events show».
4. Architecture, 6.6: replace «| Claude runs a command (A1) | a clone of the session's folder just before. After the command Werf compares sizes and dates, keeps only the items that were changed or deleted, up to 100 MB each, and removes the rest |» by «| Claude runs a command | no copy. What the file events show in the session's folder during the command is listed, after macOS has handed over the events that still wait |».
5. Architecture, 6.6: remove «| No file event in the folder during the command, after macOS has handed over the events that still wait | the clone is thrown away without comparing |⏎».
6. Architecture, 6.6: replace «Clones share their disk space with the original until one of them changes. No folder clone is made when the folder is the home folder or a disk's top folder, holds more than 20,000 items, lies in a cloud drive or on another disk than the state folder; then the command's effects are only listed. Changes found» by «A clone shares its disk space with the original until one of them changes. Changes found».
7. Architecture, 6.10: replace «compare, sizes and folder copies;» by «compare and sizes;».
8. Architecture, 7: replace «| delay added before a command of Claude | 1 s, 95%; never above 2 s | session folder of 20,000 items |» by «| delay added before a file edit of Claude | 0.2 s, 95%; never above 2 s | file of 100 MB on the same disk |».
9. Architecture, 8, AD-11: replace «A clone of the session folder before a command, reduced afterwards to what changed (A1) | only list the effects (V11);» by «A copy before each file edit; the effects of a command are only listed | a clone of the session folder before each command (A1): work and a copy of private files at every command, and no help in large folders;».
10. Architecture, 9.1: replace «What a command changes outside the session's folder, in a cloud drive, in a very large folder, or after it went to the background is at best listed.» by «What a command changes is at best listed, and Werf cannot put it back.».
11. Architecture, 9.2, T3: replace «the limit of 20,000 items is there for that reason» by «not used any more».
12. Architecture, 9.2: replace «| Folder clone with one session that edits,» by «| The list of changes with one session that edits,».
13. Architecture, 9.2: replace «| back to V11: listed only |» by «| only file edits are listed |».
14. Step 2 QUESTIONS, A1, column Approver: replace «| l1 | WRF-R84, FLOW.18, AD-11 | 23 Dec 2026: accepted as proposed by the business owner. |» by «| l1 | WRF-R84, FLOW.18, AD-11 | 23 Dec 2026: accepted as proposed by the business owner. Taken back in validation round 02-r1 (V1): no copy before a command. |».

### V1, after a no

1. Architecture, 6.6: replace «Clones share their disk space with the original until one of them changes.» by «Clones share their disk space with the original until one of them changes. Commands that run at the same moment in one folder share one clone.».

### V2, after a yes

1. Requirements, WRF-R84: replace «both settings, on this Mac only (Q35); at the limit» by «both settings, on this Mac only (Q35). The 7 days are applied while Werf runs; when it was closed for longer, the old copies go at the next start. At the limit».
2. Architecture, 5.3, state folder: replace «| 7 days and 1 GB (WRF-R84) |» by «| 7 days and 1 GB, applied while Werf runs and at every start (WRF-R84) |».

### V3, after a yes

1. Requirements, WRF-R31: replace «On a volume without a Trash, Werf warns that a replace cannot be undone (V1).» by «On a volume without a Trash, Werf warns that a replace cannot be undone (V1), and a plan from Claude replaces nothing there: the item stays and is listed.».
2. Requirements, WRF-R39: replace «On a volume without a Trash, a sync deletes nothing and lists what it left (V2).» by «On a volume without a Trash, a sync deletes nothing and lists what it left (V2); it can replace a file there, after the warning of WRF-R31.».
3. Requirements, WRF-R78: replace «On a volume without a Trash it deletes nothing and lists what it left (V2).» by «On a volume without a Trash it deletes and replaces nothing and lists what it left (V2).».
4. Architecture, 6.2, Replace without a Trash: replace «Putting back never replaces here (WRF-R84) |» by «Putting back (WRF-R84) and plans from Claude (a request, a recipe or a session) never replace here; a sync may |».
5. Architecture, 4.10, noTrash: replace «and by putting back also nothing replaced, with a list of what stayed» by «and by putting back and by plans from Claude also nothing replaced, with a list of what stayed».

The writer also adds a row to DECISIONS.md for a yes to V1, because it takes back a part of D6.

## For later steps

The new tests for phase 0 are in the edits on section 9.2 (K2, K5, K7, K12, K13, K17, K21).

| Step | From | Point |
|---|---|---|
| 3 | K1 | Criterion: a file inside a folder is saved while that folder moves to another disk; the newest version is still there. |
| 3 | K4 | Criterion: a merge by move with three skipped items; the three are still in the source folder. |
| 3 | K8 | Criterion: a target folder that is a link to a cloud folder shows "leaves the Mac" before Enter. |
| 3 | K10 | Criterion: a session's plan moved items, Werf was restarted, and the user puts them back. |
| 3 | K16 | Criterion: an item reaches the Trash while the "Empty" question is open; it stays. |
| 4 | A14 | The words in the bar must make clear that "Ask Claude" sends only the sentence, and that `?` also sends names. |

## Refuted

No finding falls away as a whole. The parts that are not kept, with the reason, are in the verdicts of K1, K5, K6, K7 and K15.

| Finding | Why it does not hold | Own quote |
|---|---|---|
