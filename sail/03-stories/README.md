# Werf: user stories (step 3)

Status: **phase 1**, the file manager of the build order (ARCHITECTURE.md 8.1), is approved by Barry (product owner), 23 Dec 2026, with D18, D20, D21 and D22. **Phase 2** is approved by Barry on 25 Dec 2026, see [its section](#build-phase-2). **Phase 3** is approved by Barry on 26 Dec 2026, see [its section](#build-phase-3). **Phase 4** is approved by Barry on 27 Dec 2026, see [its section](#build-phase-4). **Phase 6** (plugins) is approved by Barry on 29 Dec 2026, with S26 to S35 accepted (D33), see [the last section](#build-phase-6). The stories of phase 5 follow later.

**Who wrote what.** AI drafted these stories from the approved steps 1 and 2; the product owner decides.
- **main** criteria say what the approved texts already say: a requirement, a flow or one of its failure exits.
- **corner** criteria are added by AI, or carried from the validation rounds of step 2 (named in the notes of the story). Each can be refused without a change to step 1 or 2.

**Order.** The stories follow the user's day: first the two situations of the walkthrough, then the rest.

## The stories

| Story | Group | Title | Priority | Main | Corner |
|---|---|---|---|---|---|
| [US-1](US-1.md) | The two situations of the walkthrough | A download goes to a cloud folder | P1 | 10 | 3 |
| [US-2](US-2.md) | The two situations of the walkthrough | Find a file whose name I forgot | P1 | 12 | 5 |
| [US-3](US-3.md) | Browsing and the window | Browse in two panes | P1 | 19 | 5 |
| [US-4](US-4.md) | Browsing and the window | Arrange the window and the tabs | P2 | 13 | 3 |
| [US-5](US-5.md) | Browsing and the window | Make the places and the sidebar my own | P2 | 16 | 4 |
| [US-6](US-6.md) | Changing files safely | Copy and move between the panes and see it first | P1 | 18 | 11 |
| [US-7](US-7.md) | Changing files safely | No file is ever lost | P1 | 9 | 14 |
| [US-8](US-8.md) | Changing files safely | Big copies in the background, and quitting safely | P1 | 14 | 5 |
| [US-9](US-9.md) | Changing files safely | Undo, and find a wrong move back later | P1 | 14 | 8 |
| [US-10](US-10.md) | Changing files safely | Drag files to and from other apps | P1 | 11 | 4 |
| [US-11](US-11.md) | Changing files safely | Delete with a way back | P1 | 10 | 4 |
| [US-12](US-12.md) | Working fast | Go anywhere and do anything from the keyboard | P1 | 12 | 4 |
| [US-13](US-13.md) | Working fast | Make, open and rename items | P1 | 13 | 7 |
| [US-14](US-14.md) | Settings and quality | My settings, my data and an app I can rely on | P2 | 12 | 3 |
| 14 stories | | | | 183 | 80 |

US-7 is a story of the shared core, tested with the test program. The others are about the app. Open points: [QUESTIONS.md](QUESTIONS.md).

## Coverage of the requirements of phase 1

| Requirement | Criteria |
|---|---|
| WRF-R01 | US-3 (AC1, AC2) |
| WRF-R02 | US-3 (AC1); US-4 (AC6); US-14 (AC1) |
| WRF-R04 | US-3 (AC3) |
| WRF-R05 | US-3 (AC3); US-6 (AC1, AC2, AC14, AC20) |
| WRF-R06 | US-1 (AC2, AC3, AC4, AC5, AC6, AC11, AC12, AC13); US-6 (AC3, AC4, AC18, AC23, AC24, AC25); US-10 (AC3) |
| WRF-R07 | US-1 (AC2); US-5 (AC1) |
| WRF-R08 | US-5 (AC2, AC3, AC4, AC5, AC15, AC16) |
| WRF-R09 | US-3 (AC10, AC11, AC20) |
| WRF-R10 | US-3 (AC12, AC24) |
| WRF-R11 | US-2 (AC14, AC15, AC16, AC17), the floating Quick Look only |
| WRF-R17 | US-1 (AC2, AC8, AC10) |
| WRF-R18 | US-1 (AC9); US-2 (AC13); US-3 (AC20); US-6 (AC21) |
| WRF-R19 | US-2 (AC15), nothing is downloaded |
| WRF-R21 | US-1 (AC8) |
| WRF-R27 | US-11 (AC1, AC2, AC3, AC4, AC9, AC10, AC11, AC12) |
| WRF-R28 | US-11 (AC5, AC6, AC7, AC8, AC13, AC14) |
| WRF-R30 | US-7 (AC4); US-8 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC13, AC14, AC15, AC16, AC17, AC18, AC19); US-9 (AC16) |
| WRF-R31 | US-1 (AC5, AC13); US-6 (AC8, AC9, AC10, AC11, AC12, AC13, AC15, AC17, AC19, AC20, AC26, AC27, AC28, AC29); US-7 (AC7, AC9, AC16, AC17); US-10 (AC10) |
| WRF-R32 | US-1 (AC7); US-9 (AC1, AC2, AC3, AC4, AC5, AC6, AC12, AC16, AC20, AC21, AC22); US-11 (AC9); US-13 (AC17) |
| WRF-R33 | US-12 (AC8) |
| WRF-R34 | US-12 (AC2, AC3, AC4, AC12, AC14) |
| WRF-R35 | US-12 (AC5, AC6, AC7, AC13) |
| WRF-R36 | US-4 (AC12); US-12 (AC10, AC15, AC16) |
| WRF-R37 | US-4 (AC8, AC13, AC14); US-12 (AC16) |
| WRF-R44 | US-5 (AC14); US-12 (AC15); US-14 (AC1, AC2, AC3) |
| WRF-R45 | US-3 (AC14, AC15); US-12 (AC11) |
| WRF-R46 | US-3 (AC15, AC18); US-7 (AC13) |
| WRF-R47 | US-14 (AC5) |
| WRF-R48 | US-4 (AC13); US-5 (AC17); US-9 (AC14); US-14 (AC4, AC13, AC14) |
| WRF-R49 | US-2 (AC8); US-14 (AC6) |
| WRF-R50 | US-1 (AC12); US-3 (AC13, AC19, AC22, AC24); US-6 (AC16, AC20, AC21, AC29); US-7 (AC1, AC2, AC3, AC7, AC8, AC9, AC10, AC12, AC14, AC16, AC17, AC18, AC19, AC20, AC21, AC22, AC23); US-8 (AC10, AC15); US-9 (AC12, AC13, AC19, AC20, AC21); US-11 (AC12); US-14 (AC13) |
| WRF-R51 | US-7 (AC14); US-9 (AC15); US-14 (AC12) |
| WRF-R52 | US-2 (AC10); US-5 (AC17); US-7 (AC11); US-10 (AC11, AC12); US-13 (AC14, AC16); US-14 (AC15) |
| WRF-R53 | US-2 (AC6, AC16); US-13 (AC11); US-14 (AC7) |
| WRF-R54 | US-3 (AC16); US-14 (AC11) |
| WRF-R55 | US-14 (AC9) |
| WRF-R56 | US-14 (AC8) |
| WRF-R57 | US-7 (AC15) |
| WRF-R58 | US-14 (AC10) |
| WRF-R60 | US-3 (AC9) |
| WRF-R61 | US-4 (AC7, AC9) |
| WRF-R62 | US-3 (AC4) |
| WRF-R66 | US-1 (AC3, AC8); US-5 (AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC13, AC16, AC18, AC19, AC20) |
| WRF-R67 | US-2 (AC17); US-4 (AC15, AC16); US-5 (AC3); US-10 (AC14, AC15); US-13 (AC1, AC2, AC8, AC9, AC11, AC12, AC13, AC18, AC20) |
| WRF-R70 | US-3 (AC5, AC6, AC21) |
| WRF-R71 | US-2 (AC4, AC5); US-12 (AC1, AC2, AC8, AC9) |
| WRF-R73 | US-1 (AC5, AC6); US-6 (AC5, AC6, AC7, AC16, AC22); US-9 (AC9); US-13 (AC6); US-14 (AC3) |
| WRF-R81 | US-1 (AC1); US-3 (AC7, AC8, AC19, AC23); US-6 (AC22); US-13 (AC3, AC4, AC5, AC6, AC15, AC16, AC17, AC19) |
| WRF-R86 | US-2 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC9, AC10, AC11, AC12, AC13) |
| WRF-R90 | US-9 (AC7, AC8, AC9, AC10, AC11, AC13, AC14, AC15, AC17, AC18, AC19, AC22) |
| WRF-R91 | US-10 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC13) |
| WRF-R92 | US-4 (AC1, AC2, AC3, AC4, AC5, AC9, AC11, AC12) |

Every requirement of phase 1 has at least one criterion.

**Covered in part, because the rest is a later phase:**

| Requirement | Not in phase 1 | Phase |
|---|---|---|
| WRF-R05 | Tab in a terminal tab | 2 |
| WRF-R30 | terminals and Claude sessions in the quit question | 2 |
| WRF-R31, WRF-R73 | what holds only for a plan from Claude | 2, 5 |
| WRF-R32 | undo of putting back what a session changed | 2 |
| WRF-R44 | the terminal choice and the thresholds of later parts | 2 to 5 |
| WRF-R45 | the time of the first preview | 3 |
| WRF-R48 | data that later phases add, such as the stack and recipes | 2 to 5 |
| WRF-R49, WRF-R54 | git, the external terminal and Claude as outside programs | 2, 4, 5 |
| WRF-R53 | what is sent to Claude or with AirDrop | 2 to 5 |
| WRF-R56 | light and dark in the System theme, and the other themes | 3 |
| WRF-R60 | the columns for tags and git status | 3, 4 |
| WRF-R61, WRF-R92 | the lower area | 2, 3 |
| WRF-R66 | Claude sessions, the stack and tags | 2, 3 |
| WRF-R67 | Open in the terminal, Add to Stack, Get Info, Tags, Zip, Ask Claude | 2 to 5 |
| WRF-R71, WRF-R86 | `?` and "Ask Claude" | 5 |

## Coverage of the flows

| Flow | Criteria that name it | Not in phase 1 |
|---|---|---|
| FLOW.01 | US-3 (AC16, AC17); US-5 (AC10, AC19, AC20) | other views, grouping, tags, git status |
| FLOW.02 | US-4 (AC10) | the lower and right area |
| FLOW.03 | US-6 (AC7); US-7 (AC4, AC5, AC6); US-8 (AC8, AC14, AC16); US-9 (AC5); US-10 (AC7) | nothing |
| FLOW.06 | US-1 (AC10); US-6 (AC21); US-10 (AC9) | keep offline, remove download, a failed download for the preview |
| FLOW.08 | US-11 (AC3, AC4, AC7, AC13, AC14) | nothing |
| FLOW.09 | US-2 (AC7, AC8, AC9); US-12 (AC7, AC9) | "Ask Claude" |
| FLOW.10 | US-4 (AC8, AC13) | workspaces |
| FLOW.14 | US-5 (AC14); US-14 (AC2) | terminal choice, theme, row height |
| FLOW.16 | US-13 (AC7, AC10, AC14) | zip, tags |

FLOW.04, FLOW.05, FLOW.07, FLOW.11, FLOW.12, FLOW.15 and FLOW.17 to FLOW.19 are later phases.

## Not covered on purpose

- **Test program (I8):** `compare`, `changes` and `check-answer` belong to later phases. `data check` and exit code 2 have no criterion yet; they are tested as part of the program itself.
- **Proposed criteria of the validation rounds that are not in phase 1:** K8 (the mark "leaves the Mac" on a plan from Claude) and K10 (putting back a session's plan after a restart), both phase 2.
- **check_ids.py** reports the requirements and flows of the later phases as not covered. That is expected until their stories exist.

## Build phase 2

Drafted by AI on 25 Dec 2026 from the approved steps 1 and 2, approved the same day: the boat, the terminal and Claude (ARCHITECTURE.md 8.1). The rules for main and corner criteria are those of phase 1.

| Story | Group | Title | Priority | Main | Corner |
|---|---|---|---|---|---|
| [US-15](US-15.md) | The boat and the terminal | Collect files on the boat and launch them | P1 | 14 | 6 |
| [US-16](US-16.md) | The boat and the terminal | A terminal under the panes | P1 | 19 | 6 |
| [US-17](US-17.md) | The boat and the terminal | Claude in a tab, where my files are | P1 | 12 | 4 |
| [US-18](US-18.md) | The boat and the terminal | See where my Claude sessions stand | P1 | 11 | 3 |
| [US-19](US-19.md) | Claude and my files | Claude sees what I see, after my yes | P1 | 18 | 2 |
| [US-20](US-20.md) | Claude and my files | Claude proposes, I decide | P1 | 21 | 4 |
| [US-21](US-21.md) | Claude and my files | See what Claude changed, and put it back | P1 | 20 | 6 |
| [US-22](US-22.md) | Quality | The new parts are as light, private and safe as the rest | P2 | 10 | 2 |
| 8 stories | | | | 87 | 42 |

| Requirement or flow | Criteria of phase 2 |
|---|---|
| FLOW.02 | US-16 (AC20) |
| FLOW.05 | US-16 (AC3, AC4, AC10, AC12, AC13); US-17 (AC3, AC9) |
| FLOW.07 | US-15 (AC4, AC7, AC15, AC19) |
| FLOW.17 | US-17 (AC10); US-18 (AC7); US-19 (AC1, AC3, AC8, AC17); US-20 (AC1, AC6, AC11, AC12, AC13) |
| FLOW.18 | US-21 (AC1, AC8, AC9) |
| WRF-R03 | US-16 (AC1, AC7) |
| WRF-R05 | US-16 (AC14) |
| WRF-R13 | US-16 (AC2, AC19); US-17 (AC1) |
| WRF-R14 | US-16 (AC3, AC4, AC5, AC6, AC16, AC18) |
| WRF-R15 | US-17 (AC1, AC3, AC4) |
| WRF-R16 | US-16 (AC12, AC13); US-22 (AC1) |
| WRF-R24 | US-15 (AC1, AC2, AC7, AC12, AC13, AC15) |
| WRF-R25 | US-15 (AC3); US-22 (AC2) |
| WRF-R26 | US-15 (AC4, AC5, AC6, AC8, AC9, AC14, AC16, AC17, AC18, AC19); US-20 (AC9, AC10) |
| WRF-R27 | US-21 (AC14) |
| WRF-R28 | US-21 (AC21) |
| WRF-R30 | US-16 (AC10, AC11, AC15, AC24); US-17 (AC9, AC13, AC15); US-20 (AC24) |
| WRF-R31 | US-15 (AC14); US-20 (AC18, AC23) |
| WRF-R32 | US-15 (AC6); US-20 (AC5); US-21 (AC11) |
| WRF-R36 | US-16 (AC14, AC23); US-22 (AC11) |
| WRF-R37 | US-16 (AC9, AC21); US-17 (AC7) |
| WRF-R44 | US-16 (AC25); US-22 (AC1) |
| WRF-R46 | US-15 (AC20) |
| WRF-R47 | US-22 (AC4) |
| WRF-R48 | US-22 (AC2, AC10) |
| WRF-R49 | US-17 (AC10); US-22 (AC3) |
| WRF-R51 | US-21 (AC22) |
| WRF-R52 | US-16 (AC16, AC17, AC25); US-17 (AC12); US-19 (AC12, AC13, AC14, AC20); US-20 (AC14, AC15) |
| WRF-R53 | US-15 (AC8, AC9); US-17 (AC5); US-19 (AC2); US-20 (AC16); US-22 (AC5, AC9) |
| WRF-R55 | US-22 (AC12) |
| WRF-R56 | US-22 (AC7, AC11) |
| WRF-R58 | US-22 (AC6, AC9) |
| WRF-R61 | US-16 (AC1, AC20) |
| WRF-R63 | US-16 (AC2, AC8) |
| WRF-R66 | US-18 (AC1, AC12) |
| WRF-R73 | US-20 (AC3, AC4, AC16); US-21 (AC3) |
| WRF-R76 | US-15 (AC1, AC10, AC11) |
| WRF-R82 | US-19 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC13, AC15, AC16, AC17, AC18, AC19) |
| WRF-R83 | US-19 (AC20); US-20 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC11, AC12, AC13, AC14, AC15, AC16, AC17, AC18, AC19, AC20, AC21, AC22, AC23, AC24, AC25) |
| WRF-R84 | US-21 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC13, AC14, AC15, AC16, AC17, AC18, AC19, AC20, AC21, AC22, AC23, AC24, AC25, AC26) |
| WRF-R85 | US-18 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC10, AC11, AC12, AC14, AC15) |
| WRF-R88 | US-15 (AC17); US-17 (AC2, AC7, AC8, AC11, AC13) |
| WRF-R89 | US-15 (AC16); US-17 (AC5, AC6, AC12, AC14, AC16); US-18 (AC3, AC8, AC9) |
| WRF-R92 | US-16 (AC20, AC21, AC22) |

Every requirement that ARCHITECTURE.md 8.1 gives to phase 2 has at least one criterion. Validation round: [03-r2](../validation/03-r2/VERIFIED.md).

## Build phase 3

Approved by Barry (product owner), 26 Dec 2026, with D30: daily comfort (ARCHITECTURE.md 8.1). The rules for main and corner criteria are those of phase 1. One build (S12). US-23 is used by the draft for Werf Practice.

| Story | Group | Title | Priority | Main | Corner |
|---|---|---|---|---|---|
| [US-24](US-24.md) | See your files | See a file next to my files | P1 | 18 | 9 |
| [US-25](US-25.md) | See your files | Read Markdown and code | P1 | 8 | 7 |
| [US-26](US-26.md) | See your files | Everything about a file in one panel | P1 | 11 | 3 |
| [US-27](US-27.md) | See your files | Cloud files without surprises | P1 | 13 | 3 |
| [US-28](US-28.md) | See your files | A sidebar and rows that suit me | P2 | 4 | 4 |
| [US-29](US-29.md) | Arrange your files | Icons, list or columns | P1 | 18 | 3 |
| [US-30](US-30.md) | Arrange your files | Group what is in a folder | P2 | 9 | 1 |
| [US-31](US-31.md) | Arrange your files | Finder tags | P2 | 8 | 3 |
| [US-32](US-32.md) | Arrange your files | Themes | P2 | 9 | 1 |
| [US-33](US-33.md) | Quality | The new parts are as light, private and safe as the rest | P2 | 7 | 2 |
| [US-34](US-34.md) | Arrange your files | Workspaces | P2 | 11 | 7 |
| 11 stories | | | | 115 | 42 |

| Requirement or flow | Criteria of phase 3 |
|---|---|
| FLOW.02 | US-24 (AC12) |
| FLOW.04 | US-24 (AC3, AC11, AC19, AC20); US-27 (AC3, AC4, AC5) |
| FLOW.06 | US-27 (AC12, AC13, AC16) |
| FLOW.10 | US-34 (AC1, AC2, AC12) |
| FLOW.14 | US-32 (AC10) |
| FLOW.16 | US-31 (AC11) |
| WRF-R05 | US-29 (AC11, AC14) |
| WRF-R06 | US-28 (AC6); US-34 (AC4) |
| WRF-R09 | US-26 (AC5) |
| WRF-R11 | US-24 (AC3, AC5, AC7, AC16, AC22, AC23, AC27); US-25 (AC9, AC10) |
| WRF-R12 | US-25 (AC1, AC2, AC3, AC5, AC6, AC7, AC8, AC9, AC11, AC12, AC13, AC14, AC15) |
| WRF-R14 | US-29 (AC11) |
| WRF-R19 | US-24 (AC17); US-25 (AC10, AC12); US-26 (AC11); US-27 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8); US-29 (AC13) |
| WRF-R20 | US-27 (AC9, AC10, AC11, AC13, AC14, AC15) |
| WRF-R29 | US-33 (AC8) |
| WRF-R31 | US-24 (AC17, AC18) |
| WRF-R32 | US-31 (AC5) |
| WRF-R36 | US-26 (AC7); US-28 (AC4); US-29 (AC8, AC10); US-30 (AC8); US-33 (AC4); US-34 (AC18) |
| WRF-R38 | US-34 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC13, AC14, AC15, AC16, AC17, AC18) |
| WRF-R42 | US-31 (AC1, AC2, AC3, AC4, AC5, AC10, AC11) |
| WRF-R44 | US-27 (AC8); US-33 (AC5) |
| WRF-R45 | US-24 (AC14) |
| WRF-R46 | US-29 (AC17, AC19); US-30 (AC10) |
| WRF-R47 | US-33 (AC1) |
| WRF-R48 | US-28 (AC3); US-32 (AC7); US-33 (AC9); US-34 (AC3) |
| WRF-R49 | US-27 (AC16) |
| WRF-R50 | US-27 (AC14) |
| WRF-R52 | US-24 (AC25); US-25 (AC11, AC13); US-34 (AC17) |
| WRF-R53 | US-24 (AC15); US-25 (AC4); US-33 (AC2); US-34 (AC6, AC15) |
| WRF-R55 | US-33 (AC7) |
| WRF-R56 | US-32 (AC5); US-33 (AC3) |
| WRF-R58 | US-33 (AC6) |
| WRF-R59 | US-24 (AC8, AC10); US-29 (AC1, AC2, AC3, AC4, AC5, AC6, AC8, AC9, AC10, AC11, AC12, AC14, AC15, AC16, AC20, AC21); US-30 (AC6) |
| WRF-R60 | US-31 (AC6) |
| WRF-R61 | US-24 (AC1, AC2, AC7, AC13, AC24); US-29 (AC20) |
| WRF-R63 | US-24 (AC6, AC24) |
| WRF-R64 | US-29 (AC7) |
| WRF-R65 | US-24 (AC4, AC8, AC9, AC10, AC21) |
| WRF-R66 | US-28 (AC1, AC2, AC3, AC4, AC6, AC7, AC8); US-31 (AC7, AC8) |
| WRF-R67 | US-26 (AC6, AC7, AC8, AC9); US-31 (AC2) |
| WRF-R68 | US-30 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10); US-31 (AC9) |
| WRF-R69 | US-26 (AC1, AC2, AC3, AC4, AC5, AC6, AC8, AC10, AC11, AC12, AC13, AC14) |
| WRF-R71 | US-34 (AC9) |
| WRF-R73 | US-29 (AC15) |
| WRF-R79 | US-32 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10) |
| WRF-R80 | US-28 (AC5) |
| WRF-R81 | US-29 (AC12); US-30 (AC4) |
| WRF-R83 | US-29 (AC18) |
| WRF-R85 | US-28 (AC7) |
| WRF-R86 | US-31 (AC8) |
| WRF-R91 | US-29 (AC16) |
| WRF-R92 | US-24 (AC12); US-26 (AC14) |

Validation round: [03-r3](../validation/03-r3/VERIFIED.md).

## Build phase 4

Approved by Barry (product owner), 27 Dec 2026, with D32: extras (ARCHITECTURE.md 8.1). The rules for main and corner criteria are those of phase 1.

| Story | Group | Title | Priority | Main | Corner |
|---|---|---|---|---|---|
| [US-35](US-35.md) | Compare and keep the same | See how two folders differ | P1 | 12 | 14 |
| [US-36](US-36.md) | Compare and keep the same | Make one folder like the other | P1 | 11 | 14 |
| [US-37](US-37.md) | Zip files | Look into a zip file | P1 | 13 | 18 |
| [US-38](US-38.md) | Zip files | Make a zip file | P2 | 7 | 9 |
| [US-39](US-39.md) | See more in the list | See what git says about my files | P2 | 8 | 8 |
| [US-40](US-40.md) | See more in the list | Lenses | P2 | 7 | 7 |
| [US-41](US-41.md) | See more in the list | See what changed while I was away | P2 | 10 | 6 |
| [US-42](US-42.md) | Character | The duck | P3 | 5 | 3 |
| [US-43](US-43.md) | Quality | The extras are as light, private and safe as the rest | P2 | 8 | 2 |
| 9 stories | | | | 81 | 81 |

| Requirement or flow | Criteria of phase 4 |
|---|---|
| FLOW.11 | US-35 (AC14); US-36 (AC4, AC10, AC12, AC16, AC22) |
| FLOW.12 | US-37 (AC10, AC11) |
| FLOW.16 | US-38 (AC2, AC6, AC10) |
| WRF-R09 | US-40 (AC1, AC9) |
| WRF-R11 | US-37 (AC4, AC21) |
| WRF-R14 | US-37 (AC27) |
| WRF-R19 | US-35 (AC15); US-36 (AC17); US-37 (AC17); US-38 (AC16); US-39 (AC8); US-40 (AC6) |
| WRF-R24 | US-37 (AC29) |
| WRF-R26 | US-38 (AC4, AC9, AC14, AC15) |
| WRF-R30 | US-36 (AC10); US-37 (AC25, AC26); US-38 (AC6, AC13) |
| WRF-R31 | US-35 (AC21, AC22); US-36 (AC3, AC11, AC13, AC15) |
| WRF-R32 | US-35 (AC21); US-36 (AC8); US-37 (AC6, AC23); US-38 (AC5) |
| WRF-R36 | US-35 (AC11); US-38 (AC7); US-40 (AC5); US-43 (AC4) |
| WRF-R37 | US-37 (AC28) |
| WRF-R39 | US-35 (AC3, AC12, AC13, AC15, AC24); US-36 (AC1, AC2, AC3, AC5, AC6, AC7, AC9, AC11, AC12, AC13, AC14, AC15, AC17, AC18, AC19, AC20, AC21, AC22, AC23, AC24, AC25) |
| WRF-R41 | US-37 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC12, AC13, AC14, AC15, AC16, AC17, AC18, AC19, AC20, AC21, AC22, AC23, AC24, AC25, AC26, AC27, AC28, AC29, AC30, AC31) |
| WRF-R43 | US-39 (AC1, AC2, AC3, AC4, AC5, AC6, AC8, AC9, AC10, AC11, AC12, AC13, AC14, AC15); US-40 (AC3) |
| WRF-R44 | US-43 (AC5) |
| WRF-R46 | US-37 (AC15) |
| WRF-R47 | US-43 (AC1) |
| WRF-R48 | US-41 (AC8, AC14); US-43 (AC8) |
| WRF-R49 | US-39 (AC6, AC9) |
| WRF-R51 | US-37 (AC24); US-40 (AC10); US-41 (AC2, AC12) |
| WRF-R52 | US-36 (AC25); US-37 (AC12, AC13, AC22); US-39 (AC10); US-43 (AC9) |
| WRF-R53 | US-41 (AC14); US-43 (AC2) |
| WRF-R55 | US-43 (AC7) |
| WRF-R56 | US-39 (AC7); US-40 (AC7, AC13); US-41 (AC9); US-42 (AC6, AC7); US-43 (AC3) |
| WRF-R58 | US-43 (AC6, AC9) |
| WRF-R59 | US-40 (AC14) |
| WRF-R60 | US-39 (AC1, AC16) |
| WRF-R61 | US-35 (AC26) |
| WRF-R67 | US-37 (AC7); US-38 (AC1, AC2, AC3, AC8, AC11, AC12, AC13, AC16); US-43 (AC10) |
| WRF-R72 | US-40 (AC1, AC2, AC3, AC4, AC5, AC6, AC8, AC9, AC10, AC11, AC12, AC13, AC14) |
| WRF-R73 | US-35 (AC9, AC10); US-36 (AC2, AC3, AC6, AC18) |
| WRF-R74 | US-35 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC16, AC17, AC18, AC19, AC20, AC21, AC22, AC23, AC25, AC26) |
| WRF-R75 | US-41 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC10, AC11, AC13, AC15) |
| WRF-R77 | US-42 (AC1, AC2, AC3, AC4, AC5, AC8) |
| WRF-R85 | US-41 (AC5, AC10) |
| WRF-R91 | US-37 (AC29) |
| WRF-R92 | US-35 (AC18) |

## Security repair

Approved by Barry (product owner), 29 Dec 2026. From the [security review of 29 Dec 2026](../docs/security-review-2026-12-29.md) of run 5b. The rules for main and corner criteria are those of phase 1. S23 to S25 answered: built by hand from run 5b, zip limit 50,000, the secret list comes with phase 5.

| Story | Group | Title | Priority | Main | Corner |
|---|---|---|---|---|---|
| [US-44](US-44.md) | Security | Only a real session gets in, and only Werf hears it | P1 | 10 | 4 |
| [US-45](US-45.md) | Security | A strange file stays a file | P2 | 5 | 5 |
| 2 stories | | | | 15 | 9 |

| Requirement | Criteria of the security repair |
|---|---|
| WRF-R11 | US-45 (AC9, AC10) |
| WRF-R14 | US-44 (AC12) |
| WRF-R41 | US-45 (AC5, AC6) |
| WRF-R52 | US-44 (AC5, AC10, AC12, AC13, AC14); US-45 (AC1, AC3, AC4, AC7, AC8, AC10) |
| WRF-R82 | US-44 (AC1, AC2, AC3, AC4, AC8, AC9, AC11) |
| WRF-R83 | US-44 (AC6, AC8) |
| WRF-R84 | US-44 (AC5, AC7); US-45 (AC1, AC2, AC3) |
| WRF-R86 | US-45 (AC4) |

## Names of tabs, and pasting

Asked for by Barry (product owner), 29 to 31 Dec 2026 (D36, D37, D39, D40, D45, D48, D49, D50), and built by hand in runs 5e, 5f, 5h, 5j, 6e, 6i, 6j, 6k and 6l. The rules for main and corner criteria are those of phase 1.

| Story | Group | Title | Priority | Main | Corner |
|---|---|---|---|---|---|
| [US-54](US-54.md) | Terminal and Claude | Give a tab a name | P2 | 6 | 1 |
| [US-55](US-55.md) | Terminal and Claude | Paste files and images into a session | P2 | 5 | 0 |
| [US-56](US-56.md) | Terminal and Claude | See which tab needs me | P2 | 5 | 0 |
| [US-57](US-57.md) | Terminal and Claude | Go on with my sessions after a restart | P2 | 3 | 4 |
| [US-58](US-58.md) | Terminal and Claude | Put my tabs in order | P2 | 4 | 2 |
| [US-59](US-59.md) | Terminal and Claude | Keep the list of sessions short | P2 | 5 | 2 |
| [US-60](US-60.md) | Terminal and Claude | A third pane at the bottom | P2 | 5 | 2 |
| [US-61](US-61.md) | Browsing and the window | A first start that needs no explanation | P2 | 5 | 1 |
| [US-62](US-62.md) | Terminal and Claude | A workspace brings my terminals and sessions back | P2 | 6 | 2 |
| 9 stories | | | | 44 | 14 |

| Requirement | Criteria |
|---|---|
| WRF-R36 | US-54 (AC6); US-57 (AC7); US-60 (AC3); US-62 (AC5) |
| WRF-R52 | US-62 (AC8) |
| WRF-R125 | US-62 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8) |
| WRF-R54 | US-61 (AC1, AC4) |
| WRF-R124 | US-61 (AC1, AC2, AC3, AC4, AC5, AC6) |
| WRF-R37 | US-54 (AC3) |
| WRF-R53 | US-55 (AC1) |
| WRF-R61 | US-60 (AC1, AC2, AC3, AC6) |
| WRF-R63 | US-60 (AC1, AC2, AC4, AC7) |
| WRF-R92 | US-60 (AC5) |
| WRF-R89 | US-55 (AC2, AC4) |
| WRF-R118 | US-54 (AC1, AC2, AC3, AC4, AC5, AC6, AC7) |
| WRF-R119 | US-55 (AC1, AC2, AC3, AC4, AC5) |
| WRF-R88 | US-57 (AC1, AC2, AC3, AC4, AC5, AC6, AC7); US-62 (AC2) |
| WRF-R120 | US-56 (AC1, AC2, AC3, AC4, AC5) |
| WRF-R121 | US-58 (AC1, AC2, AC3, AC4, AC5, AC6) |
| WRF-R122 | US-41 (AC16) |
| WRF-R123 | US-59 (AC1, AC2, AC3, AC4, AC5, AC6, AC7) |

## One list of all subfolders, and a pane that follows

Asked for by Barry (product owner), 1 Jan 2027 (D52). Drafts: they wait for his approval.

| Story | Group | Title | Priority | Main | Corner |
|---|---|---|---|---|---|
| [US-63](US-63.md) | Browsing and the window | All files of the subfolders in one list | P2 | 5 | 5 |
| [US-64](US-64.md) | Browsing and the window | The other pane follows the selection | P2 | 4 | 3 |
| 2 stories | | | | 9 | 8 |

| Requirement | Criteria |
|---|---|
| WRF-R19 | US-63 (AC7) |
| WRF-R46 | US-63 (AC8) |
| WRF-R70 | US-64 (AC3) |
| WRF-R126 | US-63 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10) |
| WRF-R127 | US-64 (AC1, AC2, AC3, AC4, AC5, AC6, AC7) |

## Three small comforts

Asked for by Barry (product owner), 1 Jan 2027 (D53). Drafts: they wait for his approval.

| Story | Group | Title | Priority | Main | Corner |
|---|---|---|---|---|---|
| [US-65](US-65.md) | Browsing and the window | Long names get the room they need | P2 | 2 | 2 |
| [US-66](US-66.md) | Working fast | Select everything of the same kind | P2 | 2 | 1 |
| [US-67](US-67.md) | See more in the list | See where a download came from | P2 | 4 | 2 |
| 3 stories | | | | 8 | 5 |

| Requirement | Criteria |
|---|---|
| WRF-R19 | US-67 (AC5) |
| WRF-R34 | US-67 (AC3) |
| WRF-R60 | US-67 (AC1) |
| WRF-R68 | US-67 (AC4) |
| WRF-R128 | US-65 (AC1, AC2, AC3, AC4) |
| WRF-R129 | US-66 (AC1, AC2, AC3) |
| WRF-R130 | US-67 (AC1, AC2, AC3, AC4, AC5, AC6) |

## Build phase 6

Approved by Barry (product owner), 29 Dec 2026, with D33: plugins (ARCHITECTURE.md 8.1, 5.10 and 6.14), from [docs/proposal-plugins.md](../docs/proposal-plugins.md) and step 1, section 9 (WRF-R100 to WRF-R117, FLOW.20). The rules for main and corner criteria are those of phase 1. D4 is lifted for this phase, and S26 to S35 are accepted (D33, 29 Dec 2026). The findings of the second reader are worked in ([validation/06-r1](../validation/06-r1/worked-in.md)).

| Story | Group | Title | Priority | Main | Corner |
|---|---|---|---|---|---|
| [US-46](US-46.md) | Plugins | Install a plugin and say yes to it | P1 | 12 | 10 |
| [US-47](US-47.md) | Plugins | Switch plugins off, and stop one that goes wrong | P1 | 14 | 5 |
| [US-48](US-48.md) | Plugins | An action of a plugin changes files only after my Enter | P1 | 15 | 5 |
| [US-49](US-49.md) | Plugins | Columns, previews and sidebar sections from a plugin | P2 | 11 | 6 |
| [US-50](US-50.md) | Security | A contained plugin stays in its box | P1 | 10 | 10 |
| [US-51](US-51.md) | Quality | Plugins cost nothing while I do not use them | P2 | 10 | 0 |
| [US-52](US-52.md) | First plugins | Rename by pattern, PDFs and facts of notes | P2 | 6 | 6 |
| [US-53](US-53.md) | First plugins | Search with qmd from the sidebar | P3 | 6 | 1 |
| 8 stories | | | | 84 | 43 |

| Requirement or flow | Criteria of phase 6 |
|---|---|
| FLOW.20 | US-46 (AC2, AC8, AC9); US-47 (AC5, AC10, AC14); US-48 (AC8) |
| WRF-R29 | US-47 (AC9); US-51 (AC5) |
| WRF-R31 | US-48 (AC7); US-52 (AC4) |
| WRF-R32 | US-48 (AC4) |
| WRF-R47 | US-51 (AC1, AC2) |
| WRF-R48 | US-51 (AC9) |
| WRF-R52 | US-50 (AC6); US-51 (AC10) |
| WRF-R53 | US-49 (AC10); US-50 (AC4); US-51 (AC6) |
| WRF-R55 | US-51 (AC8) |
| WRF-R56 | US-51 (AC7) |
| WRF-R58 | US-47 (AC15) |
| WRF-R60 | US-49 (AC1) |
| WRF-R66 | US-49 (AC12, AC16) |
| WRF-R69 | US-49 (AC6) |
| WRF-R73 | US-48 (AC3) |
| WRF-R83 | US-48 (AC5) |
| WRF-R90 | US-48 (AC4) |
| WRF-R100 | US-47 (AC16, AC17); US-51 (AC3); US-52 (AC12) |
| WRF-R101 | US-46 (AC15) |
| WRF-R102 | US-46 (AC1, AC2, AC11, AC12, AC15, AC19, AC21) |
| WRF-R103 | US-46 (AC3, AC5, AC6, AC7, AC8, AC9, AC10, AC13, AC16, AC18, AC20, AC21, AC22); US-47 (AC4) |
| WRF-R104 | US-46 (AC3, AC4, AC14, AC17, AC19, AC22); US-50 (AC1, AC2, AC3, AC4, AC5, AC6, AC8, AC9, AC10, AC11, AC12, AC14, AC15, AC16, AC17, AC19, AC20); US-52 (AC1); US-53 (AC1) |
| WRF-R105 | US-47 (AC1, AC2, AC3, AC4, AC19); US-51 (AC4) |
| WRF-R106 | US-48 (AC1, AC2, AC3, AC16, AC17, AC18, AC20); US-53 (AC2) |
| WRF-R107 | US-48 (AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC19); US-52 (AC2) |
| WRF-R108 | US-48 (AC12, AC13, AC14, AC15); US-52 (AC6, AC7) |
| WRF-R109 | US-49 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8); US-52 (AC9) |
| WRF-R110 | US-49 (AC9, AC10, AC11, AC17) |
| WRF-R111 | US-49 (AC12, AC13, AC14, AC15, AC16); US-53 (AC2, AC3, AC6) |
| WRF-R112 | US-46 (AC5); US-50 (AC2, AC7, AC13, AC16); US-52 (AC11) |
| WRF-R113 | US-47 (AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12, AC13, AC14, AC18, AC19); US-49 (AC5); US-53 (AC4, AC5) |
| WRF-R114 | US-47 (AC15) |
| WRF-R115 | US-51 (AC1, AC2, AC4, AC5) |
| WRF-R116 | US-46 (AC13); US-52 (AC1, AC2, AC3, AC4, AC5, AC6, AC7, AC8, AC9, AC10, AC11, AC12); US-53 (AC1, AC7) |
| WRF-R117 | US-50 (AC18) |