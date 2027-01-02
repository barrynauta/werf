# Werf: journal

Started 22 Dec 2026. Operator and all approvers: Barry.

One entry per event, newest last. Entries are never rewritten; a correction is a new entry.

## Process set up (22 Dec 2026)

- Purpose: a small dual-pane file manager for macOS, for Barry's own use, instead of Path Finder (unresponsive after about two days) and ForkLift.
- SAT: pna, channel macos. Inputs: Barry's dictation of 22 Dec 2026 (`inputs/dictation/2026-12-22-features.md`). Baseline: STANDARDS.md, proposed, adapted from Quadrant's approved baseline.

## Step 1: answers carried (23 Dec 2026)

- Barry approved the baseline and answered 21 questions on 22 Dec 2026, and Q6 on 23 Dec 2026 (20,000 items in a folder, 200 on the stack, 2,000 file operations in the queue).
- Carried into 01-requirements/REQUIREMENTS.md and STANDARDS.md (STD-01 to STD-14 approved). New requirement WRF-R58, a log the user can share, from Q11.
- Counts: 58 requirements, 14 process steps, 22 questions answered, 0 open.
- Checks: check_files passes; check_ids reports only missing coverage by stories (step 3 has not started).
- Not done yet: the independent validation round of step 1, and Barry's approval of the step.

## Step 1: views added (23 Dec 2026)

- Barry's dictation of 23 Dec 2026 (`inputs/dictation/2026-12-23-views.md`) with two UI references: WRF-R59 (icons, list, columns) and WRF-R60 (choice of details). New question Q23.
- Counts: 60 requirements, 14 process steps, 22 questions answered, 1 open.

## Step 1: window areas added (23 Dec 2026)

- Barry's second message of 23 Dec 2026, with Path Finder's toolbar toggles: WRF-R61 (buttons to show or hide each area). New questions Q24 and Q25.
- Counts: 61 requirements, 14 process steps, 22 questions answered, 3 open.

## Step 1: hidden files button (23 Dec 2026)

- Barry's third message of 23 Dec 2026: WRF-R10 now asks for a toolbar button. Q25 reworded: the names in the running Path Finder show that the eye is Quick Look, not hidden files as first assumed, and the grid is Arrange.
- Counts unchanged: 61 requirements, 14 process steps, 22 questions answered, 3 open.

## Step 1: breadcrumbs added (23 Dec 2026)

- Barry's fourth message of 23 Dec 2026: WRF-R62 (breadcrumbs per pane); the row of default folders confirms WRF-R07, its list stays as answered in Q18.
- Counts: 62 requirements, 14 process steps, 22 questions answered, 3 open.

## Step 1: split bottom area, thumbnails and filmstrip (23 Dec 2026)

- Barry accepted Claude's proposal of 23 Dec 2026: WRF-R63 (split lower part), WRF-R64 (thumbnail size slider), WRF-R65 (preview follows the selection, filmstrip for images). A separate image browser is out of scope.
- Counts: 65 requirements, 14 process steps, 22 questions answered, 3 open.

## Step 1: sidebar added (23 Dec 2026)

- Barry's sixth message of 23 Dec 2026: WRF-R66 (sidebar that follows Finder's favorites and recent items). New question Q26; the proposal in Q24 now has the sidebar on at the start.
- Counts: 66 requirements, 14 process steps, 22 questions answered, 4 open.

## Step 1: Go to Folder (23 Dec 2026)

- Barry's seventh message of 23 Dec 2026: already in WRF-R35; the menu item and the default shortcut are now named. Counts unchanged.

## Step 1: right-click menu (23 Dec 2026)

- Barry's eighth message of 23 Dec 2026: WRF-R67 (right-click menu, with new folder and new text file). New question Q27 for the full list.
- Counts: 67 requirements, 14 process steps, 22 questions answered, 5 open.

## Step 1: Q23 to Q27 answered and carried (23 Dec 2026)

- Barry accepted all proposals. Carried into WRF-R11, R59, R60, R61, R66 and R67; new WRF-R68 (Arrange) from Q25.
- Counts: 68 requirements, 14 process steps, 27 questions answered, 0 open.
- Not done yet: the independent validation round of step 1, and Barry's approval of the step.

## Step 1: size panel (23 Dec 2026)

- Barry's ninth message of 23 Dec 2026: WRF-R69 (panel with the size of the selected item). New question Q28: all metadata, in the core or as a plugin.
- Counts: 69 requirements, 14 process steps, 27 questions answered, 1 open.

## Step 1: history buttons (23 Dec 2026)

- Barry's tenth message of 23 Dec 2026: WRF-R70 (Back and Forward).
- Counts: 70 requirements, 14 process steps, 27 questions answered, 1 open (Q28).

## Step 1: Q28 answered and carried (23 Dec 2026)

- Barry chose one built-in Info panel. Carried into WRF-R69.
- Counts: 70 requirements, 14 process steps, 28 questions answered, 0 open.
- Not done yet: the independent validation round of step 1, and Barry's approval of the step.

## Logo (23 Dec 2026)

- Made by Barry with Gemini from a text by Claude, in the style of Paddle's logo. Original in `inputs/logo/`, cropped version in `docs/logo.png`. The app icon is not made yet.

## Mock-up of the main window (23 Dec 2026)

- Barry agreed to Claude's recommendations on ten ideas, the calmer start screen and four themes (`inputs/dictation/2026-12-23-views.md`). This changes the start state decided in Q24.
- Throwaway clickable mock-up in `04-ux-ui/mockups/main-window.html`, made-up files. Not in it: columns, tags, the time slider.
- Still to do: Barry's reaction, then carry the choices into the requirements, then the validation round.

## Step 1: ideas, themes and start screen carried (23 Dec 2026)

- Barry accepted the mock-up. Carried: WRF-R71 to WRF-R80 and FLOW.15; the start state in WRF-R61 changed (Q24). The time slider is a known limit.
- The boat picture has no background any more and fits all four themes.
- New questions Q29 to Q32.
- Counts: 80 requirements, 15 process steps, 28 questions answered, 4 open.
- Not done yet: the independent validation round of step 1, and Barry's approval of the step.

## Step 1: Q29 to Q33 answered and carried (23 Dec 2026)

- Barry accepted all five choices, with Harbour as the start theme (Q33). Carried into WRF-R53, R59, R73, R75, R78 and R79. Barry's duck picture walks along the long copy in the mock-up.
- Counts: 80 requirements, 15 process steps, 33 questions answered, 0 open.
- Next: validation round 1 of step 1 (lenses requirements and consistency, one verifier).

## Two decisions during validation round 1 of step 1 (23 Dec 2026)

- D1: Werf runs outside the App Sandbox, with the hardened runtime (ADR-001). NAT-10 is changed for Werf through `rules-own.json`; RULES.md generated again (75 rules, 1 own).
- D2: emptying the Trash asks for a confirmation. To carry into WRF-R28 and FLOW.08 when the verifier is done.

## Validation round 1 of step 1 verified (23 Dec 2026)

- Lenses requirements and consistency: 61 findings in, 42 clusters kept (1 blocker, 15 major, 26 minor), 0 refuted. The blocker is settled by D1.
- Nine questions, V1 to V9. V9 answered: one window, two panes by default. V1 to V8 and the plain corrections wait for Barry. Nothing is carried yet.

## Validation round 1 of step 1 carried (23 Dec 2026)

- Barry accepted V1 to V8 (V9 answered before). V1 to V9, D2 and the plain corrections of VERIFIED.md are worked in. The answer names V1 to V8; the plain corrections were shown in the same question, and come back at the approval of step 1.
- New: WRF-R81 (open and sort), FLOW.16 (right-click actions).
- Counts: 81 requirements, 16 process steps, 42 questions answered, 0 open. check_files passes; check_ids shows only the coverage findings that wait for step 3.
- Next: Barry's approval of step 1, then step 2 (architecture). The points for later steps are in validation/01-r1/VERIFIED.md.

## Werf becomes a Claude-driven file manager (23 Dec 2026)

- Barry asked for one more round before approving step 1, and accepted the whole proposal: D3 (Claude sees and uses Werf), D4 (no plugins in version 1), D5 (no batch rename screen).
- Added: WRF-R82 to WRF-R88, FLOW.17 to FLOW.19, Q34 to Q38 (open). Taken out: WRF-R22, WRF-R23, WRF-R40, FLOW.13; their ids are not used again.
- Counts: 85 requirements, 18 process steps, 42 questions answered, 5 open.
- Next: validation round 2, on the new and changed parts only (one reviewer, one verifier).

## Q34 to Q38 answered (23 Dec 2026)

- Barry accepted all five. The answers go into the requirement texts together with the results of validation round 2, so the text does not change under the reviewer.

## Validation round 2 of step 1 carried (23 Dec 2026)

- One reviewer (both lenses) and one verifier on the Claude parts: 20 findings in, 18 clusters kept (0 blocker, 9 major, 9 minor), 0 refuted.
- Barry accepted all questions and corrections. Q34 to Q38, K1 to K18 and V10 to V12 are worked in.
- The repository is on GitHub, private: https://github.com/barrynauta/werf. The history was cleaned first (author address and session links). Changes go through a branch and a pull request.
- The mock-up follows: a tab that Claude opens waits behind, a plan of a session waits as a notice, a session outside Werf asks first.
- Counts: 85 requirements, 18 process steps, 50 questions answered, 0 open.
- Next: Barry's approval of step 1, then step 2 (architecture), which starts with the tests under "For later steps" in both VERIFIED.md files.

## Step 1 approved (23 Dec 2026)

- Q39: dragging items onto a Claude session, WRF-R89 added. One case was added while writing it down: when the session is asking a question, the path is copied instead, because dropped text could count as an answer.
- Barry approved step 1.
- Counts: 86 requirements, 18 process steps, 51 questions answered, 0 open.
- Next: step 2 (architecture), starting with the tests under "For later steps" in both VERIFIED.md files.

## The owner's words written as requirements (23 Dec 2026)

- At Barry's request the literal quotes in the input files, questions, decisions, ADR-001 and this journal are now written as requirements and decisions. No requirement and no decision changed.
- The approval of step 1 is recorded again on the new wording, with the same approver and date.

## Repository made public (23 Dec 2026)

- Barry agreed to make Werf public. The screenshots of other apps are not part of the repository; the descriptions in `inputs/ui-references/README.md` stay.
- Public repository: https://github.com/barrynauta/werf. Pull requests 1 to 3 from before that date are in a private archive.

## Step 2 started: tests on the Mac (23 Dec 2026)

- Barry agreed to start step 2 with small tests. Results in 02-architecture/SPIKE.md: 10 passed or partly passed, 3 not tested yet (pCloud, cloud actions, Full Disk Access in a terminal).
- Next: the architecture draft.

## Step 2 drafted (23 Dec 2026)

- ARCHITECTURE.md, QUESTIONS.md (A1 to A12) and the proposed ADR-002 (five packages). All 86 requirements are covered.
- A1 and A8 change an earlier answer (V11, Q26); A3, A4 and A7 sharpen one. Step 1 stays as approved until Barry answers.
- Next: Barry's answers, then a validation round.

## Answers to A1 to A12 (23 Dec 2026)

- Barry accepted A1 to A12 as proposed. What they change in step 1 is worked in (D6): WRF-R66, R83, R84, R86 and one line of section 7. The approval of step 1 is recorded again on that text.
- ADR-002 (five packages) is accepted.
- Cloud test (A6): Dropbox and iCloud Drive passed. The Google Drive app was not running and pCloud was not mounted, so these wait.
- Barry asked what happens when Werf is closed. Step 1 covered only a running copy, so this became question A13.

## Spotlight instead of qmd (D7, 23 Dec 2026)

- Barry decided in another session that Werf finds files with Spotlight and has no link of its own to a knowledge base. Worked into step 1, the architecture draft and the mock-up. It replaces Q38 and A7.
- A quick check: a text search in a large folder took 0.2 s with Spotlight, a name search over all source folders 1.7 s.
- That Claude turns a vague question into Spotlight searches is a proposal only: question A14.
- Step 1 waits for Barry's approval of this change.
- Barry accepted A13 (closing Werf): D8, worked into WRF-R30, FLOW.05 and ARCHITECTURE.md 6.11.

## Validation round 1 of step 2, A14 and the walkthrough (23 Dec 2026)

- One reviewer with four lenses, one verifier: 23 findings in, 22 clusters kept (1 blocker, 11 major, 10 minor), 0 refuted. The corrections without a choice are worked in, and come back at the approval.
- The blocker: a move of a folder to another disk could delete a file that was saved during the copy. Werf now deletes only files that it copied and that did not change.
- Open for Barry: V1 (drop the folder copy of A1), V2 (old copies go at the next start), V3 (replacing on a disk without a Trash).
- Barry accepted A14 (D9), and seven changes after a walkthrough of the mock-up (D10). Both came through another session.
- Added while writing D10 down: "newest" in Downloads means date added, and a name clash on a folder that is not in view opens that folder in the other pane.
- Step 1 waits for Barry's approval of D7 to D10.

## Six more changes from the owner (D11, 23 Dec 2026)

- After a pass over earlier answers that ruled something out, Barry agreed to six changes. Five are worked in: build order, a list of recent moves, "Always allow for this folder", own favorites, dragging with any application. New: WRF-R90 and WRF-R91.
- The sixth, a warning when a session starts in a folder without safety copies, waits for 02-r1 V1: when the folder copy is dropped, the warning holds for every folder.
- Filled in, for Barry's approval: recent moves go back 30 days and can be put back; a folder dropped between two favorites becomes a favorite; WRF-R18 and WRF-R21 move to phase 1 with the cloud drives.
- Counts: 88 requirements, 18 process steps.
- Answer to 02-r1 V1: the folder copy stays, as a setting (D12), against the advice of the review. The warning of the sixth change is worked in with it.

## Step 1 approved again (23 Dec 2026)

- Barry accepted 02-r1 V2 and V3, and approved step 1 with D7 to D12.
- Counts: 88 requirements, 18 process steps, 0 open questions.
- Next: a short check of the changed parts of the architecture, then Barry's approval of step 2.

## Validation round 2 of step 2 and resizing (23 Dec 2026)

- One fresh agent read only the changed parts: 11 findings (5 major, 6 minor), no questions. All 24 edits are worked in. Two of them make WRF-R06 and WRF-R08 clearer.
- Drag and drop with other applications is not tested yet; four tests are added to phase 0.
- D13: Barry wants to change the size of the panes by dragging. New: WRF-R92, also in the mock-up. Filled in for his approval: the minimum sizes, and what a double click does on the other edges.
- Counts: 89 requirements, 18 process steps, 0 open questions. Steps 1 and 2 wait for Barry's approval.
- Barry tried the mock-up and missed two things: adding a folder to the favorites by dragging, and the contents of text files in the preview. Both are in now. WRF-R66 also names the title and the space below the list as a place to drop, for his approval.
- D14: Barry did not recognise the marks on the divider. They now show only after "Compare", and explain themselves. Each section of the sidebar can be hidden, and tags are off at the start. Filled in for his approval: half of the names of the smaller folder with at least three, and Compare and Sync as two steps of one thing.
- The mock-up now copies a differing item from the active pane, as V5 says; before, it took the newer one.

## Steps 1 and 2 approved (23 Dec 2026)

- Barry approved step 1 with D7 to D14 and step 2, the architecture, and said yes to putting both on the public repository.
- Next: the trial app of phase 0 for the open tests of section 9.2, and step 3, the user stories.

## Phase 0 started, step 3 drafted for build phase 1 (23 Dec 2026)

- The trial app answers the open tests of section 9.2; results are in [trial/RESULTS.md](trial/RESULTS.md). Two designs use their fallback: Quick Look loads web content for a web page, and git status downloads online only files.
- Step 3 for build phase 1: 14 stories with 207 criteria (151 main, 56 corner), ordered by the user's day. The main criteria come from the approved texts; the corner cases are AI's.
- Open for Barry: S1 to S4. S2 would change the approved build order.

- Barry accepted S1 to S4 (D15). The floating Quick Look moves to phase 1. Counts of step 3: 14 stories, 211 criteria (155 main, 56 corner). Step 2 waits for approval of D15, together with step 3.
- Validation round 1 of step 3: 15 findings (13 major, 2 minor), all worked in; 233 criteria (166 main, 67 corner). Most were rules of step 1 or 2 that no criterion would have caught.
- Open for Barry: 03-r1 V1 to V5, normal actions of a file manager that nobody had written down.

- Barry accepted 03-r1 V1 to V5 (D16). Counts of step 3: 14 stories, 245 criteria (177 main, 68 corner). Steps 1, 2 and 3 wait for one approval.
- Barry approved steps 1, 2 and 3 (phase 1) as they are now, with D15 and D16. The approval of step 1 is not in `validation/approvals.json` yet: the tool now asks for a WALKTHROUGH.md, or a reason why there is none. The walkthrough was done on 23 Dec (D10), before that file existed.
- Barry accepted the reason for the missing walkthrough file (`walkthrough_skipped` in `lifecycle.yaml`); the approval of step 1 is recorded.
- The results of phase 0 are in the architecture (D17). Two designs fell back: no git status in cloud drives, web pages and mails as text. Untested points use their fallback, so step 4 can start.
- Barry approved step 2 with D17, and step 3 again without changes.
- Step 4 drafted for phase 1: 9 screens, 8 dialogs, 439 texts, 37 keys. Open for Barry: U1 to U4. No independent check yet.
- Barry answered U1 to U4 (D18). U2 went against the proposal: folders always on top. Counts of step 3: 246 criteria (178 main, 68 corner).
- Validation round 1 of step 4: 14 findings (10 major, 4 minor), all worked in; 445 texts. The Trash gets a barrel and a duck (D19). Open for Barry: 04-r1 V1 to V4.
- Barry accepted 04-r1 V1 to V4 (D20). Counts: 253 criteria (183 main, 70 corner), 453 texts. Steps 1 to 4 wait for one approval.
- The two barrels for the Trash are in `04-ux-ui/art/`, cut out from the pictures of the owner.
- Barry approved steps 1 to 4, with D18 to D20 and the three pictures. Next is step 5, the build plan.
- 24 Dec 2026: steps 5 and 6, the app of phase 1 is built and repaired (runs 2 and 2b), good enough with 254 of 255 criteria. Waiting for Barry's own check. See `factory/components/werf/RUN-JOURNAL.md`.
- Barry approved the requirements of Werf Practice (D23, WRF-R93 to WRF-R99, P1 to P3) and wants workspaces in a next version, see `docs/`. Neither is worked into the seven steps yet.
- 25 Dec 2026: run 2c repairs the two weak spots O6 and O7, good enough with 254 of 255 criteria. Barry started to use the app himself.
- 25 Dec 2026: app icon chosen by Barry: a wooden boat with two blue folders, seen from the front, on harbour blue. Made by Barry with Gemini from a text by Claude, original in `inputs/logo/`. The boat is a little larger than in the original (cut to 88 percent, centred on the boat); only 16 and 32 pixels use the largest cut (78 percent). It goes into the app with phase 2.
- 25 Dec 2026: phase 2 started at Barry's ask. Step 3 drafted: 8 stories (US-15 to US-22) with 153 criteria, 122 main and 31 corner, after validation round 03-r2 (two lenses, no blockers); questions S5 to S10. The icon is D24.
- 25 Dec 2026: step 4 of phase 2 drafted: 4 screens, 3 dialogs, 224 texts and 8 sketches, after validation round 04-r2 (one reviewer, no blockers); all 153 criteria have a place. The answers A15 and A16 are worked into 3.2 and 5.9 of the architecture. The boat picture is cut into two layers, so the boat goes down behind the waves. Approved by Barry on 25 Dec 2026, with "Put on the Boat" as the name in the menu (U5).
- 25 Dec 2026: Barry approved the stories and the price of build phase 2 (70 to 100 USD, no stop at a fixed amount) and the start of the build.
- 25 Dec 2026: Barry replaced the boat by six pictures of his own, made with Gemini: one per step of the load. Cut out of their background and checked on four colours. The layers and the drawn icons are gone.
- 25 Dec 2026: a second reader (Sonnet) checked the 153 criteria of phase 2 against the test contract: 35 testable at once, 113 after 18 gaps were closed, 5 for a person. All 18 gaps and 9 contradictions are worked into the architecture (D27), after a comparison with Claude Code 2.1.358 itself. US-16 AC17 and AC25 also go to a person.
- 26 Dec 2026: steps 5 and 6 of phase 2 built and tested: the boat, the terminal, Claude sessions and the new icon. Run 3 is good enough with 400 of 401 criteria. Run 3b repairs two faults that its design review found: earlier versions could be lost, and pasted text could run a command (D29). The builder's 14 choices are accepted (D28). Waiting for Barry's own check.
- 26 Dec 2026: Barry used run 3b for real and found that start hooks hung in a Claude tab below Downloads. Repaired by hand and tested again as run 3c.
- 26 Dec 2026: phase 3 is one build with workspaces in it (D30). Stories US-24 to US-34 (155 criteria), step 2 additions, screens, 140 texts and four themes, after two rounds with a second reader (03-r3, 04-r3; one blocker in the first, none in the second). Barry approved the screens on the sketches, the price (70 to 100 USD, on his subscription, no stop) and the start of the build.
- 26 Dec 2026: phase 3 built and tested (run 4, then run 4b with two changes by Barry, D31): 552 of 553 criteria, no failed scenario.
- 27 Dec 2026: phase 3 merged (PR 18). Barry skips Werf Practice for now and asks for the next phase, without a limit on the price. Steps 3 and 4 of phase 4 drafted: US-35 to US-43 with 161 criteria after one round with a second reader (03-r4), 110 texts, one sketch and the additions of step 2. Open for Barry: S17 to S22.
- 27 Dec 2026: Barry approved the stories, the screens and all six proposals of phase 4, and the start of the build (D32).
- 29 Dec 2026: phase 4 built and tested (run 5, then run 5b with the repair of one security fault): 705 of 710 criteria, one failed scenario that is a mistake in the test.
- 29 Dec 2026: the owner asked for the plugin system, on its own branch `plugins`. Steps 1 to 4 of build phase 6 drafted from docs/proposal-plugins.md and the sandbox trial: WRF-R100 to WRF-R116 and FLOW.20 (step 1, section 9), 5.10 and 6.14 with the test build (step 2), US-46 to US-53 with 110 criteria (step 3), 98 texts, the Plugins tab and D18 (step 4). Not approved; D4 stands. Open for the owner: Q40 to Q49, A18 to A21, S26 to S32.
- 29 Dec 2026: the owner accepted S26 to S35 and asked that plugins are built and tested outside Werf (D33). The findings of the second reader of phase 6 (06-r1, 16 findings) are worked in: open plugins write only their own folders, a tighter contained profile (not tried yet, a trial step comes before the build), process groups, disk limits, the runtime in the fingerprint. The stories have 122 criteria (84 main, 38 corner).
- 29 Dec 2026: Barry approved steps 1 to 4 of phase 6 and the start of the build (PR 23 merged, D33). Q40 to Q49 and A18 to A21 are followed as proposed, as the stories say, until the owner decides. Run 6 prepared.
- 29 Dec 2026: sessions that a program started are left out of the list of Claude sessions (D34, US-18/AC13), repaired by hand in run 5d. Run 6 started before it and needs the same patch.
- 29 Dec 2026: the preview area opens and closes with the selection (D35, US-24/AC26), also in run 5d.
- 29 Dec 2026: terminal and Claude tabs can be renamed, and files and images can be pasted into a session (D36, WRF-R118, WRF-R119, US-54, US-55), built by hand in run 5e on top of run 5d. Run 6 needs this patch too.
- 30 Dec 2026: a Claude tab glows slowly while Claude asks something, and has a white dot when Claude got ready out of view (D37, WRF-R120, US-56), built by hand in run 5f on top of run 5e. The owner tried run 5e: names and pasting work, also an image in a real session. Run 6 needs this patch too.
- 30 Dec 2026: Quick Look no longer closes the next file when the user goes quickly from file to file (D38, US-24/AC27), repaired by hand in run 5g on top of run 5f. Run 6 needs this patch too.
- 30 Dec 2026: after a restart the Claude tab in view goes on by itself and the others when they are opened; tabs can be dragged; the link to Dropbox shows a folder with an arrow; tooltips come after 0.4 seconds and explain the dot of a change (D39, WRF-R88 changed, WRF-R121, WRF-R122, US-57, US-58, US-41/AC16), built by hand in run 5h on top of run 5g. Run 6 needs this patch too.
- 30 Dec 2026: the finished Claude sessions fold into one line and can be cleared, and a session that goes on after a restart is in the list once (D40, WRF-R123, US-59), built by hand in run 5j on top of run 5i. The owner tried run 5h: dragging tabs works, and the Dropbox icon looks good. Run 6 needs this patch too.
- 30 Dec 2026: run 6 finished, the plugin system: 819 of 851 criteria, 21 failed scenarios and two major findings in its design review. The two are repaired by hand in run 6b, together with the changes of runs 5d to 5j (D41, US-46/AC21, US-49/AC17). Before the first real use a person still checks the contained level by hand (S32), and the 15 open questions of its report wait for the owner.
- 30 Dec 2026: the owner installed run 6b. While Claude Code wrote the checklist for the check of the contained level by a person (S32), its tries found two holes in the profile. Both are closed by hand in run 6c, with the heading that the preview made of the properties of a note (D42, US-50/AC19 and AC20, US-25/AC15). The checklist and its test plugin are in `trial/plugin-box-check/`. The check itself still waits for the owner. Open: the approval screen does not say which folder a plugin may read as its runtime.
- 30 Dec 2026: the approval screen names the folder of the runtime that a contained plugin may read (D43, US-46/AC22), built by hand in run 6d on top of run 6c.
- 30 Dec 2026: the owner did the check of the contained level by a person (S32) on run 6d: 34 tries, 0 to look at, and he agrees with the profile (D44). Contained plugins may be used for real.
- 30 Dec 2026: the button of the preview area went from the toolbar to the lower area, where it opens a third pane; the preview area at the right is gone (D45, US-60, US-24 changed), built by hand in run 6e.
- 30 Dec 2026: everything about how the app is made moved into `sail/`, as in Quadrant (the owner's ask). The pictures of the main README stay in `docs/`; the proposals, later ideas and the security review went to `sail/docs/`. No specification changed. Paths in older entries, reviews and run records are the old ones.
- 30 Dec 2026: The source code is in `app/` and the acceptance tests are in `tests/`, at the top of the repository, because that is what visitors look for (the owner's ask). `05-code/` and `06-testing/` point there. The run folders keep their own records. Both hold the state of run 6e.
- 30 Dec 2026: the owner installed run 6e and checked the third pane. Run 6f shows whole dates in a narrow Info pane (US-26/AC14) and brings US-60 into the black-box suite; `app/` and `tests/` hold run 6f.
- 30 Dec 2026: a click on a Claude session in another app brings that app to the front, in Warp with the tab of the session (D46, US-18), built by hand in run 6g; it was a later idea until now.
- 30 Dec 2026: in a large folder the Git repository that a command works in can be put back (D47, US-21), built by hand in run 6h; an install test on a clean Mac gives three points to repair (`docs/install-test-20261230.md`).
- 30 Dec 2026: the first start needs no explanation (D48, US-61), built by hand in run 6i: folders open with a click and are remembered, About Werf, and a guide for friends in `docs/GUIDE.md`.
- 30 Dec 2026: a workspace also brings back its terminals and Claude sessions, and a key opens it (D49, US-62), built by hand in run 6j. The story waits for the approval of the owner.
- 31 Dec 2026: the owner tried run 6j. A Claude tab in which nothing was typed came back with an error of Claude Code, and that error could not be copied; both are repaired by hand in run 6k (D50, US-57/AC6 and AC7). US-62 is approved.
- 31 Dec 2026: the repair of run 6k did not work with the real Claude Code, as the owner found; repaired in run 6l, with a stand-in that behaves like the real one (D50, US-57/AC6).
- 31 Dec 2026: Werf runs from macOS 26 (D51, ADR-003), tried on virtual Macs with macOS 15, 26 and 27 (`docs/older-macos-20261231.md`). Only version numbers, one line in `stack.sh` and one own test changed; no run folder was made.
- 1 Jan 2027: two ideas from QSpace and Bloom are specified and written (D52, US-63 and US-64), away from the Mac of the owner. Built and tested on a Mac of GitHub: 496 unit tests of the core and the app passed, and 251 of 259 app scenarios. Seven of the eight that failed also failed there on 31 Dec; `us18_brings_its_app` failed once and passed in the next run. One of 123 system tests fails there (US-44/AC12, Full Disk Access of a shell); it was not compared with main. Before a merge: try it on the Mac of the owner, write the screen steps for the two features (they are `@wip`), and make the reference pictures of the menus again if they differ.
- 1 Jan 2027: three small comforts (D53, US-65 to US-67), built on top of the branch of D52, with the Macs of GitHub for the build and the tests. The screen steps were written on 2 Jan.
- 2 Jan 2027: D52 and D53 are finished as run 6m: screen steps, traceability, build log and two repairs (`factory/components/werf/RUN-JOURNAL.md`). The owner still has to try it and to approve the details.
