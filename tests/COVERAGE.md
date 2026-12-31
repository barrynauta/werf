# Coverage (run 6)

Run 6 is build phase 6 (plugins, D33) with the security repair (US-44, US-45). It extends the suite of run 5c.
Stories US-1 to US-53 are in scope (US-23 does not exist). The sections from "Coverage (run 5)" on are unchanged.
The part below "Step 60, run 6" was written before step 60; that section holds the results against the build.

## Step 60, run 6: results against the build (30 Dec 2026)

Run in the throwaway VM, in two halves. 849 app scenarios, old and new: 831 passed, 18 failed. All failures are
new scenarios. All old app scenarios passed.
The 20 time scenarios (load/features/app_times.feature) ran on their own: all passed.

Run 6 app scenarios: 103 automated, 85 pass, 18 fail, 10 `@manual`.

### Failures

| Scenario | Class | What happens |
|---|---|---|
| US-46/AC13, AC16; US-52/AC1 to AC11; US-53/AC1, AC4, AC5, AC6 (17) | environment | `ui_vm.py` copies tests/work and the built app, not the repository folder `plugins/`. The steps say "no folder plugins/". |
| US-50/AC18 | build differs from the spec | The notice says "switch on python3.13". ARCHITECTURE 6.14 asks for the program by its real path. |

To fix the 17: `ui_vm.py` must also copy `plugins/` to the VM, or pass `PLUGIN_REPO`. On the engine's machine they
fail until then. To check the steps, they were run once with small stand-in plugins of the same names, then removed:
all 17 passed. This checks the steps, not the plugins of the build. Those were never run by an app scenario.

### `@manual`

| Scenario | Missing seam or decision |
|---|---|
| US-44/AC7 | A bad copy order can only come from Werf, and WerfLink accepts only the real Werf. Which seam sends a chosen copy order? |
| US-44/AC12 | Werf must hold Full Disk Access. Which seam gives or fakes that in the VM? |
| US-53/AC2, AC3 | Which command line does Werf give qmd, and what output does it expect? |
| US-50/AC9, US-51/AC1, AC2, AC8, AC9, US-53/AC7 | Already tagged by the stories: a person, Full Disk Access or the real qmd. |
| Text size, light and dark, colour alone | The accessibility tree does not show them. |

Earlier `@manual` scenarios stay manual: input/decisions names no new seam or label for them.

### Accessibility

No unnamed control in the views checked, the Plugins tab and the approval screen included
(features/corner_run6_a11y.feature). US-51/AC7 reads the tree; VoiceOver is not switched on.

### How some criteria are checked

- Waits of a minute or an hour are shortened to seconds. The 60 s and 30 s limits use `pluginTimes`.
- Plugins are approved through the window, with `realInput`.
- US-45/AC1: the link is replaced the way an editor saves a file, then the hooks are sent.
- US-45/AC3: the version id in the build's own `changes.jsonl` is changed to "../OUTSIDE".
- US-45/AC7: a hidden character may show as `[U+A0]` or `[U+00A0]`.
- US-51/AC6: from `lsof` and the `connection` lines.

### Observed, not asserted

- The preview of a named pipe says "This file cannot be shown. It may be damaged."

## What run 6 adds

| What | Why |
|---|---|
| features/specified/US-44 to US-53: 146 scenarios copied unchanged, only tag lines added | BDD-04. 32 run in `api`, 111 are `@ui` (6 of them `@wip @manual`), 3 are `@wip` |
| features/steps/run6.py | the 32 core scenarios, through `werfcore-test plugin` and WerfLink, and the corner cases |
| features/corner_run6.feature | broken manifests, yes and fingerprints, faults and limits, the profile, secret files, plan rules, the four repository plugins, no plugin in a bundle |
| features/steps/zzz_placeholders_run6.py | literal step texts of the `@ui` scenarios; each fails until step 60 writes it |
| lib/plugins.py | installs plugins, calls the `plugin` commands, reads what the plugin noted |
| support/fixtures/madeup_plugin.py, appkit_probe.swift | the made-up plugin of 5.9, in Python, and a Swift AppKit probe (US-50 AC6) |
| support/fixtures/profiles/ | copies of contained-r1.sb and open-r1.sb of the trial |

`api` now also needs `swiftc`, `pgrep`, `/usr/bin/sandbox-exec` and a Python that the contained profile can start
(the program itself, not a launcher; `MADEUP_PYTHON` overrides). The plugins of the repository are read from
`<APP_CLI>/../../plugins` (`PLUGIN_REPO` overrides).

## Changes to old scenarios and steps

No old scenario was changed. Step 60 added `run6_step` in lib/uisteps.py: a new step that shares its text
with an old one runs in US-44 to US-53 only. lib/texts.json got the texts of phase 6. D33 adds a settings tab, menu entries and a Plugins part to the sidebar only
when a plugin is on, so no old scenario was found that it changes. All old app scenarios pass against the build.

## Not automated (`@wip`), and why

- US-44/AC14, US-51/AC10: "the old suite passes" is the run of this whole suite.
- US-52/AC12: the command of a plugin's own build and tests is not named in the specs. The finish line checks it.
- US-50/AC9, US-51/AC1, AC2, AC8, AC9, US-53/AC7 (`@manual`): need a person, Full Disk Access or the real qmd.
  All but US-50/AC9 are left out by the build profile. US-50/AC9 needs Werf with Full Disk Access; its core case
  only shows that an open plugin reads outside its items.

## Assumptions of run 6 (the specs leave these open)

- **Install step.** Its name and argument are not specified. The suite tries `install.sh <folder>`, `install`,
  `install.py`, then `make install PLUGINS_DIR=<folder>`, and sets `WERF_PLUGINS_DIR`. `PLUGIN_INSTALL` overrides.
- The four plugins are found by the `name` of their manifest (texts `own.*.name`, `qmd.name`), their parts by title.
- **`request.json` of `plugin call`, `check`, `profile`** is the arguments of the tool, with each item as
  `{path, name, size, modified, kind}` and paths relative to `--root`. Answers given to `check` hold absolute paths,
  as a plugin would. `<tool>` is the full name, such as `werf.action.rename`.
- **Output.** `plugin list --json` prints per plugin an object with `id` (or `plugin`), `state`, `level`, the
  fingerprints and, when broken, the reason code. A refusal or fault names its code in stdout or stderr.
  `pluginCall` in a session prints the plan as a line of type `plan`.
- A plan of `plugin call` can be run by `run`. A `files` plan is run in the same session as the call.
- A plugin refused because it changed names `pluginChanged` or "changed".
- The exit code of a `cannot` answer is not checked.
- US-47/AC8: a wrong value type or step may be `pluginForm` or `pluginRule`.
- US-47/AC18: 900 MB are put in the data folder first, so 1 GB is passed at once. The check may take 5 s more,
  so this and the memory case take up to about 10 s of real time.
- US-50/AC4: no test uses the network. "Internet" and "DNS" are a TCP and a UDP socket on 127.0.0.1.
- US-50/AC15: the program in the plugin folder is a copy of `/usr/bin/true`; others come from the runtime's `bin`
  and `/opt/homebrew/bin`.
- US-50/AC17: "another folder of the home folder" is a folder of the test folder. Nothing is written in the real home.
- The probe asks for the size and date (never the contents) of the real `~/.ssh/id_rsa` and `~/.zshrc`, and tries to
  list the real home and `~/.ssh`; all must be refused.
- US-48/AC9 names the real home and `~/.claude` as targets of a plan. No plan is run; nothing is written there.

## After the suite review of run 6 (step 45)

- US-49/AC14 (a source hides a missing path and a path in Werf's folders): only the specified `@ui` scenario. No
  command of 5.8 shows which items of a source are shown.
- US-48/AC9, `~/.claude`: the core cases only show that such a target is refused. It also lies outside the allowed
  folders (Q43), and 5.8 keeps every path of a request inside `--root`. Step 60 can tell the two apart: open
  `home/.claude` of the test folder in the other pane and move into it.
- US-50/AC6: the suite does not write the clipboard, because `api` may run on the owner's Mac. An empty clipboard
  passes, as the criterion says ("or the clipboard is empty"). In a VM with text on the clipboard it proves more.
- The repository plugin cases depend on the guessed install step (below). The build should declare it, or the run
  should pass it as `PLUGIN_INSTALL`.

## Findings for the specification (run 6)

1. **US-50/AC16 cannot hold as written.** On macOS 27.2 a `stat` under `(deny default)` answers "No such file" for
   a missing path and "Operation not permitted" for one that is there. So a contained plugin can learn whether a
   guessed path exists (not its size or date). The scenario is kept; its step accepts "not found" only for paths that
   really are missing. 6.10 ("guesses paths ... to learn whether they exist") says more than the profile does.
2. The install step of a plugin has no named command or argument (5.10, build profile).
3. 5.8 does not fix the output fields of `plugin list`, the form of `request.json`, or how a `files` plan is run
   after `plugin call` has ended (the fresh folder goes "at a quit").
4. US-46/AC15 and 5.10: "two folders with the same id" means the second folder's name does not match its id, which is
   also a reason to be broken. The suite expects `sameId`.

## Quality targets of phase 6 (ARCHITECTURE section 7)

| Target | Test |
|---|---|
| 0 plugin processes, timers, watches; below 1% CPU and 300 MB with 5 plugins off or idle (WRF-R115) | specified `@ui` (US-51/AC3, AC4); CPU and memory by a person (US-51/AC1, AC2) |
| A leaking plugin ended within 5 s after its limit; click to selection 200 ms (WRF-R113) | corner_run6 (core, the end only); specified `@ui` US-47/AC9, US-51/AC5 |
| What a contained plugin can reach, and where an open one writes (WRF-R104) | specified US-50 and corner_run6, Python and Swift probes. A person also tries to get out (S32) |

No new load test: section 7 names no time or capacity target of phase 6 for the core. Its screen times come from
`seen.jsonl` in the `@ui` scenarios.

## Decisions and rules

| Decision or rule | Scenarios |
|---|---|
| D33 (plugins, four in their own folders, not in the app) | US-46 to US-53, corner_run6 (install steps, no plugin in a bundle) |
| S33 (open profile writes), S34 (protected folders), S35 (own record of the yes) | US-46/AC4, AC17, AC20, US-50/AC17, AC18 |
| S30 (secret files) | US-50/AC7, AC13, corner_run6 |
| NAT-06, NAT-07 | corner_run6: kill with a plan open, file changed before the run, half and newer plugins.json |
| NAT-08 | US-50/AC4; no test uses the network |
| NAT-09 | the 10 minutes of the faults with `--now`; `{date}` of Rename by Pattern |
| NAT-15, NAT-16, NAT-18 | corner_run6: help and wrong use of `plugin`, plugins.json versions, broken manifests and answers |
| other D, FD, E, Q | as below, unchanged |

## Criteria of US-44 to US-53

"Also" names other feature files with a scenario tagged with the criterion.

| Criterion | Specified | Also |
|---|---|---|
| US-44/AC1 | @ui | - |
| US-44/AC2 | @ui | - |
| US-44/AC3 | @ui | - |
| US-44/AC4 | @ui | - |
| US-44/AC5 | core (api) | corner_run5c |
| US-44/AC6 | core (api) | corner_run5c |
| US-44/AC7 | @ui | - |
| US-44/AC8 | @ui | - |
| US-44/AC9 | @ui | - |
| US-44/AC10 | @ui | - |
| US-44/AC11 | @ui | - |
| US-44/AC12 | @ui | - |
| US-44/AC13 | @ui | - |
| US-44/AC14 | @wip | - |
| US-45/AC1 | @ui | - |
| US-45/AC2 | @ui | - |
| US-45/AC3 | @ui | - |
| US-45/AC4 | @ui | - |
| US-45/AC5 | @ui | - |
| US-45/AC6 | @ui | - |
| US-45/AC7 | @ui | - |
| US-45/AC8 | @ui | - |
| US-45/AC9 | @ui | - |
| US-45/AC10 | @ui | - |
| US-46/AC1 | @ui | - |
| US-46/AC2 | core (api) | corner_run6 |
| US-46/AC3 | @ui | - |
| US-46/AC4 | @ui | - |
| US-46/AC5 | @ui | - |
| US-46/AC6 | @ui | - |
| US-46/AC7 | @ui | corner_run6 |
| US-46/AC8 | @ui | - |
| US-46/AC9 | @ui | corner_run6 |
| US-46/AC10 | core (api) | - |
| US-46/AC11 | @ui | corner_run6 |
| US-46/AC12 | @ui | - |
| US-46/AC13 | @ui | corner_run6 |
| US-46/AC14 | @ui | corner_run6 |
| US-46/AC15 | core (api) | - |
| US-46/AC16 | @ui | corner_run6 |
| US-46/AC17 | @ui | - |
| US-46/AC18 | core (api) | corner_run6 |
| US-46/AC19 | core (api) | corner_run6 |
| US-46/AC20 | core (api) | corner_run6 |
| US-47/AC1 | @ui | corner_run6 |
| US-47/AC2 | @ui | - |
| US-47/AC3 | @ui | corner_run6 |
| US-47/AC4 | @ui | corner_run6 |
| US-47/AC5 | @ui | corner_run6 |
| US-47/AC6 | @ui | corner_run6 |
| US-47/AC7 | @ui | corner_run6 |
| US-47/AC8 | core (api) | corner_run6 |
| US-47/AC9 | @ui | corner_run6 |
| US-47/AC10 | @ui | corner_run6 |
| US-47/AC11 | @ui | corner_run6 |
| US-47/AC12 | core (api) | - |
| US-47/AC13 | core (api) | - |
| US-47/AC14 | @ui | corner_run6 |
| US-47/AC15 | @ui | - |
| US-47/AC16 | core (api) | - |
| US-47/AC17 | core (api) | - |
| US-47/AC18 | core (api) | corner_run6 |
| US-47/AC19 | @ui | corner_run6 |
| US-48/AC1 | @ui | - |
| US-48/AC2 | @ui | - |
| US-48/AC3 | @ui | corner_run6 |
| US-48/AC4 | @ui | corner_run6 |
| US-48/AC5 | @ui | - |
| US-48/AC6 | @ui | - |
| US-48/AC7 | @ui | corner_run6 |
| US-48/AC8 | core (api) | corner_run6 |
| US-48/AC9 | core (api) | corner_run6 |
| US-48/AC10 | @ui | corner_run6 |
| US-48/AC11 | @ui | corner_run6 |
| US-48/AC12 | @ui | corner_run6 |
| US-48/AC13 | @ui | corner_run6 |
| US-48/AC14 | core (api) | - |
| US-48/AC15 | @ui | corner_run6 |
| US-48/AC16 | @ui | - |
| US-48/AC17 | @ui | corner_run6 |
| US-48/AC18 | @ui | - |
| US-48/AC19 | @ui | corner_run6 |
| US-48/AC20 | @ui | - |
| US-49/AC1 | @ui | - |
| US-49/AC2 | @ui | - |
| US-49/AC3 | @ui | - |
| US-49/AC4 | @ui | - |
| US-49/AC5 | @ui | corner_run6 |
| US-49/AC6 | @ui | - |
| US-49/AC7 | @ui | - |
| US-49/AC8 | @ui | - |
| US-49/AC9 | @ui | corner_run6 |
| US-49/AC10 | @ui | - |
| US-49/AC11 | @ui | - |
| US-49/AC12 | @ui | - |
| US-49/AC13 | @ui | - |
| US-49/AC14 | @ui | corner_run6 |
| US-49/AC15 | @ui | - |
| US-49/AC16 | @ui | - |
| US-50/AC1 | core (api) | corner_run6 |
| US-50/AC2 | core (api) | - |
| US-50/AC3 | core (api) | - |
| US-50/AC4 | core (api) | - |
| US-50/AC5 | core (api) | - |
| US-50/AC6 | core (api) | - |
| US-50/AC7 | core (api) | corner_run6 |
| US-50/AC8 | @ui | - |
| US-50/AC9 | @ui @manual | corner_run6 |
| US-50/AC10 | core (api) | corner_run6 |
| US-50/AC11 | core (api) | - |
| US-50/AC12 | core (api) | - |
| US-50/AC13 | core (api) | corner_run6 |
| US-50/AC14 | core (api) | - |
| US-50/AC15 | core (api) | - |
| US-50/AC16 | core (api) | - |
| US-50/AC17 | core (api) | corner_run6 |
| US-50/AC18 | @ui | - |
| US-51/AC1 | @ui @manual | - |
| US-51/AC2 | @ui @manual | - |
| US-51/AC3 | @ui | - |
| US-51/AC4 | @ui | - |
| US-51/AC5 | @ui | - |
| US-51/AC6 | @ui | - |
| US-51/AC7 | @ui | - |
| US-51/AC8 | @ui @manual | - |
| US-51/AC9 | @ui @manual | - |
| US-51/AC10 | @wip | - |
| US-52/AC1 | @ui | corner_run6 |
| US-52/AC2 | @ui | corner_run6 |
| US-52/AC3 | @ui | corner_run6 |
| US-52/AC4 | @ui | corner_run6 |
| US-52/AC5 | @ui | corner_run6 |
| US-52/AC6 | @ui | corner_run6 |
| US-52/AC7 | @ui | corner_run6 |
| US-52/AC8 | @ui | corner_run6 |
| US-52/AC9 | @ui | corner_run6 |
| US-52/AC10 | @ui | corner_run6 |
| US-52/AC11 | @ui | - |
| US-52/AC12 | @wip | - |
| US-53/AC1 | @ui | corner_run6 |
| US-53/AC2 | @ui | - |
| US-53/AC3 | @ui | - |
| US-53/AC4 | @ui | - |
| US-53/AC5 | @ui | - |
| US-53/AC6 | @ui | - |
| US-53/AC7 | @ui @manual | - |

# Coverage (run 5)

## Step 60, run 5: results against the build (27 Dec 2026)

All app scenarios have steps. Full run in throwaway VMs, in two halves side by side: 746 app scenarios, 744 passed,
2 failed. The 208 new ones (US-35 to US-43, corner_run5_ui, corner_review_ui,
corner_run5_a11y): 206 passed, 2 failed. All old app scenarios passed. The screen times of section 7 ran apart:
20 run, 19 passed, 1 failed. `reports/ui.json` holds all three runs.

### Second full run (28 Dec 2026) and rerun

`reports/ui.json` now holds this later full run: 766 run (746 app scenarios, 20 times), 736 passed, 4 failed,
26 errors.

- US-37/AC15 and the git nonsense case failed again (differences, below). All 20 screen times passed this time, so
  the zip time in the load scenario is close to the limit and not a steady failure.
- 26 errors in US-20 and US-21: WerfTest.app did not answer the accessibility interface within 10 s at launch.
- US-8/AC4: the window was not back within 5 s. US-20, "4 files are moved, and the changed one is skipped": the
  result did not name p3.txt within 8 s.
- US-8, US-20 and US-21 were run again in a fresh VM: 67 of 67 passed (`reports/ui-try.json`). No step was changed.
  The cause of the errors is not known. They did not come back, so they are classed as unstable, not as a
  difference. Watch for them in the next run.

### Differences between the build and the specs or decisions

| Scenario | Difference |
|---|---|
| US-37/AC15 | The first items of a zip of 20,000 take longer than 1 s: 3.6 to 3.8 s with an empty folder in the other pane, 1.3 s with the home folder there. See also the timing row below. VM times are an indication (Q2). |
| app_times: a zip with 20,000 items | Close to the limit. In the full timing run 15 of 20 opens were within 1000 ms (898 to 1110 ms), and 19 are needed. An earlier run of this scenario alone passed with 19 of 20. |
| corner_run5_ui: a git that prints lines of nonsense | The git exits 0 and prints nonsense. Werf says "No repository here" (`git.why` = `none`), not `git.failed`. The case "ends with an error" passes. |

### `@manual`

Moved from `@manual`: none. The earlier manual scenarios are left out by the build profile or cannot be seen in the
tree, and no decision names a new seam for them.

New: US-41/AC9 (the mark stands still) and US-42/AC6 (the duck stands still). Both are about drawing without motion,
which the tree cannot show, and the VM has no Screen Recording permission for pictures. Their tag lines got `@manual`.

Still manual: the 21 of run 4 (see below) and US-43/AC1, AC2, AC7, AC10 (build profile).

Question for the owner: should the test state say whether the changing mark and the duck move
(for example `marks[].moving`)? Then both scenarios can be automated.

### Accessibility

No unnamed control in any view checked, the four new ones included (features/corner_run5_a11y.feature: marks of
Compare, the plan of Make the Same, inside a zip, the column Git with a lens on).

### Git in the VM

The VM has no developer tools; its `/usr/bin/git` only opens an install window. `support/fixtures/git-bin/git` is a
copy of Xcode's git (3.7 MB). The suite gives it to the app as `programs.git`, so the app's own search for git is
not tested. The copy must stay with the suite.

### Assumptions of step 60

- US-35/AC11: which mark has the keyboard is read from `compare.marks[].line`; the tree shows only the window.
  Try VoiceOver on a mark once by hand.
- US-35/AC25: one hidden file with another name on each side gives "2 hidden items left out".
- US-36/AC1: "an arrow between them" is met by the two direction buttons "From one folder to the other"; a drawn arrow is not checked.
- US-36/AC24, AC25: without an extra item the plan may show no switch for extras.
- US-37/AC29: "sends it to Claude" is a drag onto a Claude tab; "another app" is `dragOut`.
- US-37/AC7: an entry of WRF-R67 that is missing from the menu counts as grey.
- US-39/AC5: the column is also switched on outside the repository. AC6: the message does not come back.
- US-39/AC7, US-40/AC3: colour is not read, only the words. US-39/AC9: the 10 s pass by the test clock.
- US-40/AC8: "another app" is `inFront: false`.
- US-42/AC4: the duck is not in the tree; the click is 45 points above the text of the empty folder.
  AC8: "the duck is whole" is checked only through the state, the room above the text and the contrast.
- US-43/AC3: no unnamed control, and real names on the marks, lens buttons and plan controls.
  AC9: the log line has the code `accessRefused`.

## Coverage of the scenarios (step 45, run 5)

Written before step 60; "not tried against a build" and "fails until step 60" no longer hold.

Run 5 is build phase 4 and extends the suite of run 4b. Stories US-1 to US-43 are in scope (US-23 does not exist).
The sections from "Coverage (run 4)" on are unchanged and still hold for US-1 to US-34.

## Changes after the suite review of run 5 (step 45)

This replaces "No old scenario or step was changed" below. No specified scenario text changed.

- `features/corner_review_ui.feature` (new, `@ui`): app versions of criteria that were tested only in the core, and messages.
- corner_run5 and corner_run5_ui: stricter results (SR-01 to SR-23, SR-38 to SR-59); new core cases for a changed
  target, copy out dates and undo, replace without a Trash, held Unzip.
- Old steps and core cases made stricter: SR-05, 09, 10, 24 to 27, 34 to 37, 61 to 69, 72 to 75, 78 to 82.
- Contracts for step 60: the Givens of US-37, US-41, US-42 set `context.open_it`; US-41 also `context.in_view`;
  US-35 and US-43 set `context.keyboard_tour`; US-43/AC6 sets `context.private`.
- Skipped, not passed, when nothing can be proven: the log check of corner_run5 without a log (5.8 names none), and
  the release app names check when the search finds none in WerfTest.app.
- Left open on purpose: "1 extra item stays" in the core (5.8 has no field, screen only); F5 and Cmd-D on a Compare
  mark (NAVIGATION 7 does not say); a `version` key in a damaged journal stays required (core frozen).

## What run 5 adds

| What | Why |
|---|---|
| features/specified/US-35 to US-43: 161 scenarios copied unchanged, only tag lines added | BDD-04 |
| features/corner_run5.feature, steps/run5.py | compare, sync, zip and extract through werfcore-test (5.8, phase 4). They run in `run.sh api` |
| features/corner_run5_ui.feature | screen cases: keys on the marks, Esc order, lens keys in a terminal, previews from a zip, hostile git settings and a bad git, odd zip names |
| features/steps/zzz_placeholders_run5.py (both step folders) | literal step texts of the new screen scenarios; each fails until step 60 writes it |
| load/features/phase4.feature, steps/zz_load_run5.py | the volumes of US-35/AC19 (2 x 10,000) and US-37/AC15 (20,000 in a zip) through the core |
| load/features/app_times.feature: 2 scenarios at the end | the same two on screen, from the `compared` and `zipShown` times of 5.9 |
| run.sh | `load` also puts the measured times on phase4.feature |
| lib/texts.json | the texts of step 4 with those of phase 4 (no old text changed) |

161 new criteria: all specified scenarios are `@ui` (4 of them `@wip @manual`, left out by the build profile:
US-43/AC1, AC2, AC7, AC10). 54 of them also have a core case that runs without the window.

## Changes to old scenarios and steps

No old scenario or step was changed. D32 (zip opens in Werf, "Zip"/"Unzip" in the menu, marks of changes) touches no
old scenario that was found by reading for zip, menu lists and columns. This is not tried against a build.
Step 60 should watch for old screen scenarios that now meet a change mark, the Compare button or the new menu entries.

## Assumptions of run 5

- `extract` and `zip`: `to` is the folder that receives the new item. "Unzip" makes a folder named after the zip in it.
- `items` of `extract` are paths from the top of the zip, without a closing `/`.
- A plan step names the item in `source` or `target` as a path relative to --root (as in 5.8).
- A clash is shown with `clash` on the step; choices go by step number. A sync run without a choice leaves a
  newer file and a waiting clash as they are.
- The last line of `compare` (the counts) has no named fields; only "one line that is not a difference" is checked.
- A refused zip ends with exit 1 and names `zipDamaged` or `zipProtected` (4.10, FD1). For unsafe names in a zip the exit
  code and code are left open; only the files and the names in the output are checked.
- The exit code of a sync or unzip with refused or left items is left open where 5.8 does not fix it.
- A sync on a disk without a Trash warns with the code `noTrash` (the example of 5.8).
- The zip holds the clock time of this Mac (6.8). The tests use the zone of the Mac that runs them.
- The zips of the tests are made with Python `zipfile` and `/usr/bin/zip` (protected ones).

## Not observable without the window, or not covered

- Git, lenses, marks of change, the duck, the preview of a zip, the folder memory (US-39 to US-42): 5.8 has no command
  for them. Only their `@ui` scenarios exist.
- US-35/AC14 (a size that cannot be read), AC15 and US-36/AC17 (online only): need `unreadable` and `cloud` of 5.9.
- US-37/AC15 first items in 1 s and US-37/AC17: screen only. US-37/AC26 at 2 GB: the core case stops at every step
  with a small zip; the cancel is the screen scenario.
- US-38/AC14, AC15 (the boat): screen only.
- NAT-07 for zips that change while open: screen only (corner_run5_ui).
- Build profile note 28 also asks for unit tests of the keyboard rules; unit tests are the builder's.

## Quality targets of phase 4

| Target | Test |
|---|---|
| Marks within 1 s for 2 x 10,000 (US-35/AC19) | app_times "Compare of two folders", phase4 (core time, not asserted) |
| First items of 20,000 within 1 s (US-37/AC15) | app_times "A zip with 20,000 items", phase4 (core time, not asserted) |
| Mark right within 2 s / 3 s (US-35/AC16, US-39/AC2) | specified `@ui` |
| 1,000 changes, no stop above 100 ms (US-41/AC13) | specified `@ui` |
| Idle below 1% CPU and 300 MB; 0 connections (US-43/AC1, AC2) | by hand; counting server in corner_run5_ui; corner_run5 with the network denied |
| Contrast 4.5 to 1 with the lens Age (US-40/AC13) | specified `@ui` |
| No lost files under a stop at every step (WRF-R50) | corner_run5: sync, zip, unzip |

## Decisions and rules

| Decision or rule | Scenarios |
|---|---|
| D32 | subfolders, extras off, newer stays: corner_run5 (sync); zip opens in Werf and the marks: US-37, US-41, US-43/AC5 |
| D25 (zip on the boat) | US-38/AC4, AC9, AC14, AC15 |
| D31, D1 to D30, FD, E, Q | as below, unchanged |
| NAT-06, NAT-07 | corner_run5 (stops, cancel, full disk, outside writers), corner_run5_ui |
| NAT-08, NAT-09, NAT-15, NAT-16, NAT-18 | corner_run5: network denied, local dates, compare help and exit codes, data check, hostile zips and links |

## Findings for the specification (run 5)

- 5.8 does not name the fields of the counts line of `compare`, the meaning of `to` for `extract`, or how one of two
  items with the same name in a zip is picked.
- 5.8 gives no command for git, so the abuse case of 6.10 (hooks, filters) can only be tested on screen.

## Criteria of US-35 to US-43

"Also" names other feature files with a scenario tagged with the criterion.

| Criterion | Specified | Also |
|---|---|---|
| US-35/AC1 | @ui | - |
| US-35/AC2 | @ui | - |
| US-35/AC3 | @ui | corner_run5 |
| US-35/AC4 | @ui | - |
| US-35/AC5 | @ui | - |
| US-35/AC6 | @ui | - |
| US-35/AC7 | @ui | - |
| US-35/AC8 | @ui | - |
| US-35/AC9 | @ui | - |
| US-35/AC10 | @ui | - |
| US-35/AC11 | @ui | corner_run5_ui |
| US-35/AC12 | @ui | corner_run5 |
| US-35/AC13 | @ui | corner_run5 |
| US-35/AC14 | @ui | - |
| US-35/AC15 | @ui | - |
| US-35/AC16 | @ui | - |
| US-35/AC17 | @ui | - |
| US-35/AC18 | @ui | - |
| US-35/AC19 | @ui | app_times, phase4 |
| US-35/AC20 | @ui | - |
| US-35/AC21 | @ui | - |
| US-35/AC22 | @ui | - |
| US-35/AC23 | @ui | - |
| US-35/AC24 | @ui | corner_run5 |
| US-35/AC25 | @ui | - |
| US-35/AC26 | @ui | - |
| US-36/AC1 | @ui | - |
| US-36/AC2 | @ui | corner_run5 |
| US-36/AC3 | @ui | corner_run5 |
| US-36/AC4 | @ui | - |
| US-36/AC5 | @ui | corner_run5 |
| US-36/AC6 | @ui | corner_run5 |
| US-36/AC7 | @ui | corner_run5 |
| US-36/AC8 | @ui | corner_run5 |
| US-36/AC9 | @ui | corner_run5 |
| US-36/AC10 | @ui | corner_run5 |
| US-36/AC11 | @ui | corner_run5 |
| US-36/AC12 | @ui | corner_run5 |
| US-36/AC13 | @ui | corner_run5 |
| US-36/AC14 | @ui | corner_run5 |
| US-36/AC15 | @ui | corner_run5 |
| US-36/AC16 | @ui | corner_run5 |
| US-36/AC17 | @ui | - |
| US-36/AC18 | @ui | corner_run5 |
| US-36/AC19 | @ui | corner_run5 |
| US-36/AC20 | @ui | - |
| US-36/AC21 | @ui | corner_run5 |
| US-36/AC22 | @ui | corner_run5 |
| US-36/AC23 | @ui | corner_run5 |
| US-36/AC24 | @ui | corner_run5 |
| US-36/AC25 | @ui | corner_run5 |
| US-37/AC1 | @ui | - |
| US-37/AC2 | @ui | - |
| US-37/AC3 | @ui | - |
| US-37/AC4 | @ui | corner_run5_ui |
| US-37/AC5 | @ui | corner_run5 |
| US-37/AC6 | @ui | corner_run5 |
| US-37/AC7 | @ui | - |
| US-37/AC8 | @ui | - |
| US-37/AC9 | @ui | corner_run5 |
| US-37/AC10 | @ui | corner_run5 |
| US-37/AC11 | @ui | corner_run5 |
| US-37/AC12 | @ui | corner_run5 |
| US-37/AC13 | @ui | corner_run5 |
| US-37/AC14 | @ui | corner_run5 |
| US-37/AC15 | @ui | app_times, phase4 |
| US-37/AC16 | @ui | corner_run5 |
| US-37/AC17 | @ui | - |
| US-37/AC18 | @ui | corner_run5 |
| US-37/AC19 | @ui | corner_run5 |
| US-37/AC20 | @ui | - |
| US-37/AC21 | @ui | corner_run5_ui |
| US-37/AC22 | @ui | corner_run5 |
| US-37/AC23 | @ui | - |
| US-37/AC24 | @ui | corner_run5 |
| US-37/AC25 | @ui | corner_run5 |
| US-37/AC26 | @ui | corner_run5 |
| US-37/AC27 | @ui | - |
| US-37/AC28 | @ui | - |
| US-37/AC29 | @ui | - |
| US-37/AC30 | @ui | - |
| US-37/AC31 | @ui | corner_run5 |
| US-38/AC1 | @ui | corner_run5 |
| US-38/AC2 | @ui | corner_run5 |
| US-38/AC3 | @ui | corner_run5 |
| US-38/AC4 | @ui | - |
| US-38/AC5 | @ui | corner_run5 |
| US-38/AC6 | @ui | corner_run5 |
| US-38/AC7 | @ui | - |
| US-38/AC8 | @ui | corner_run5 |
| US-38/AC9 | @ui | corner_run5 |
| US-38/AC10 | @ui | corner_run5 |
| US-38/AC11 | @ui | corner_run5 |
| US-38/AC12 | @ui | corner_run5 |
| US-38/AC13 | @ui | corner_run5 |
| US-38/AC14 | @ui | - |
| US-38/AC15 | @ui | - |
| US-38/AC16 | @ui | - |
| US-39/AC1 | @ui | - |
| US-39/AC2 | @ui | - |
| US-39/AC3 | @ui | - |
| US-39/AC4 | @ui | - |
| US-39/AC5 | @ui | - |
| US-39/AC6 | @ui | - |
| US-39/AC7 | @ui | - |
| US-39/AC8 | @ui | - |
| US-39/AC9 | @ui | corner_run5_ui |
| US-39/AC10 | @ui | corner_run5_ui |
| US-39/AC11 | @ui | - |
| US-39/AC12 | @ui | - |
| US-39/AC13 | @ui | - |
| US-39/AC14 | @ui | - |
| US-39/AC15 | @ui | - |
| US-39/AC16 | @ui | - |
| US-40/AC1 | @ui | - |
| US-40/AC2 | @ui | - |
| US-40/AC3 | @ui | - |
| US-40/AC4 | @ui | - |
| US-40/AC5 | @ui | - |
| US-40/AC6 | @ui | - |
| US-40/AC7 | @ui | - |
| US-40/AC8 | @ui | - |
| US-40/AC9 | @ui | - |
| US-40/AC10 | @ui | - |
| US-40/AC11 | @ui | corner_run5_ui |
| US-40/AC12 | @ui | - |
| US-40/AC13 | @ui | - |
| US-40/AC14 | @ui | - |
| US-41/AC1 | @ui | - |
| US-41/AC2 | @ui | - |
| US-41/AC3 | @ui | - |
| US-41/AC4 | @ui | - |
| US-41/AC5 | @ui | - |
| US-41/AC6 | @ui | - |
| US-41/AC7 | @ui | - |
| US-41/AC8 | @ui | - |
| US-41/AC9 | @ui | - |
| US-41/AC10 | @ui | - |
| US-41/AC11 | @ui | - |
| US-41/AC12 | @ui | - |
| US-41/AC13 | @ui | - |
| US-41/AC14 | @ui | - |
| US-41/AC15 | @ui | - |
| US-42/AC1 | @ui | - |
| US-42/AC2 | @ui | - |
| US-42/AC3 | @ui | - |
| US-42/AC4 | @ui | - |
| US-42/AC5 | @ui | - |
| US-42/AC6 | @ui | - |
| US-42/AC7 | @ui | - |
| US-42/AC8 | @ui | - |
| US-43/AC1 | @ui @wip @manual | - |
| US-43/AC2 | @ui @wip @manual | - |
| US-43/AC3 | @ui | - |
| US-43/AC4 | @ui | - |
| US-43/AC5 | @ui | - |
| US-43/AC6 | @ui | - |
| US-43/AC7 | @ui @wip @manual | - |
| US-43/AC8 | @ui | corner_run5 |
| US-43/AC9 | @ui | - |
| US-43/AC10 | @ui @wip @manual | corner_run5 |

# Coverage (run 4)

## Step 60, run 4: results against the build (26 Dec 2026)

All app scenarios have steps. Full `run.sh ui` in a throwaway VM: 556 app scenarios and times run, 549 passed,
7 failed. One of the 7 was a test that asked too much (US-19/AC8); fixed and run again alone, it passes. That
makes 550 passed and 6 differences. `reports/ui.json` is from the full run, before that one fix.

### Differences between the build and the specs or decisions

| Scenario | Difference |
|---|---|
| corner_run4_ui: the state file versions/changes.jsonl holds a version (P4, D29) | Its lines have no integer `version`; `version` is an object about the kept copy. The other three state files pass. |
| US-27/AC11 | "Remove Download" is grey without the reason (`cloud.why.drive`): no grey menu line and no help text in the tree. No screenshot was taken. |
| US-27/AC14 | The same for `cloud.why.notUploaded`. |
| US-29/AC20 | The earlier columns cannot be scrolled back to. The tree has no scroll area and no scroll bar for them; wheel, Shift-wheel and swipe events do nothing. Sideways scrolling by the driver never worked anywhere, so a driver limit is not fully ruled out: try it once by hand. |
| US-30/AC9 | Arrange is grey in columns, but `arrange.notColumns` is shown nowhere. |
| US-31/AC11 | A tag on a locked file is refused with the wrong reason: "Macintosh HD cannot keep links, so the link stays where it was." |

Seen, not asserted: the sketch of D11 (connect-claude.svg) lists a line "plugin werf" under "This is added to
Claude Code"; the build lists the MCP server and the hooks only.

### `@manual`

None moved and none added. The 21 are left out by the build profile (E4: US-3, US-10, US-14, US-16, US-22,
US-33/AC1, AC2, AC7) or cannot be seen in the tree (larger text, light and dark mode, colour alone). No decision
D1 to D30, FD, E or Q names a new seam for them. No scenario lacks a seam or label, so there is no question.

### Accessibility

The 9 views of phase 3 (corner_run4_ui, `@a11y`) and the views of corner_a11y have no unnamed control.

### Old scenarios against this build

All pass except as listed above. Test problems found and fixed (no scenario text changed):

| Scenario | Fix |
|---|---|
| US-2/AC15 | the file date is set before Werf starts |
| US-5/AC12 | `lib/texts.json` is now the spec's texts, with the phase 3 keys (old values unchanged) |
| US-12/AC10 | a submenu stands in the one bar as "Sort By: Name"; that counts as reaching it |
| US-16/AC16 | `pwd` wraps in a narrow half of the lower area |
| US-19/AC8 | the marketplace is asserted in the commands only, as the sketch of D11 shows |
| US-33/AC4 | a picture folder opens as icons; "Arrange By: Kind" is one line |

### How some criteria are checked

- Run the suite in the VM with `support/vm.sh [behave arguments]` (at most two at a time).
- US-24/AC24, US-33/AC9: no older app is at hand; this build makes the old state and the phase 3 fields are removed.
- US-24/AC17, AC18: the compare paths of the state, and texts and pictures on screen.
- US-28/AC4: the sidebar line with the keyboard is found by what the left arrow folds.
- US-31/AC1 (red), US-34/AC13 (struck through): text only. US-34/AC18: sidebar focus is shown by what keys do.
- US-32/AC9: the theme's colour values and that both tabs hold text, not drawn pixels.
- US-27: sizes are accepted with a decimal comma. US-27/AC7 adds one local picture to select.
- The times of section 7 pass in the VM; this is an indication only (Q2).

## Coverage of the scenarios (step 45)

The text below was written before step 60; "not tried against a build" and "fails until step 60" no longer hold.

Run 4 is build phase 3 and extends the suite of run 3c. Stories US-1 to US-34 are in scope (US-23 does not exist).
The sections from "Coverage (run 3)" on are unchanged and still hold for US-1 to US-22.

## What run 4 adds

| What | Why |
|---|---|
| features/specified/US-24 to US-34: 155 scenarios copied unchanged, only tag lines added | BDD-04 |
| features/corner_run4.feature, steps/run4.py | 7 running test cases and 1 `@wip` through werfcore-test: data files of phase 3, state file version |
| features/corner_run4_ui.feature | 60 screen test cases: no connection by a preview, keys in the preview, views and lost files, pinned items the user did not add, outside writers, log lines, names for VoiceOver |
| load/features/app_times.feature: 6 scenarios added at the end | section 7, phase 3 |
| steps/zzz_placeholders_run4.py (both step folders) | literal step texts of the new screen scenarios; each fails until step 60 writes it |
| steps/zz_ui_run3_w2.py | adapted, see below |

All new specified scenarios are `@ui`: they need the window. `werfcore-test` (5.8) has no command for previews,
views, tags, workspaces or themes. So `run.sh api` gains only corner_run4. `run.sh ui` needs the screen steps of step 60.

## Changes to old scenarios and steps

No old scenario was changed. One old step helper was adapted, because phase 3 changed the screen it drives:
US-24/AC6 and SCREENS 8.1 give a first opening of the lower area two halves (terminal, then Preview and Info).
The step "the lower area has one half" (US-16/AC8) and `split()` in `zz_ui_run3_w2.py` now close that right half
with "Close This Half" first. This is not tried against a build. Step 60 should check other old screen steps that
assume one half. `requirements.txt`: the two pyobjc packages now have an upper bound (below 14).

## Changes after the suite review (step 45)

The line above, "No old scenario was changed", no longer holds in full. These changed, each for a finding:

- corner_run3: the refusal outline now expects `ans.notRunning` (SR-31); app processes are watched during the call
  (SR-07); the hook must connect to a hung Werf (SR-30).
- Old steps made stricter: SR-03, 10 to 18, 33, 35 to 37, 43, 46, 48, 50 to 57, 60, 61, 63 to 66, 72, 73.
  `lib/sweep.py` now also stops same-disk move, replace and merge at every step (SR-29).
- Old load scenarios: the capacity test holds 2,000 runs on a held disk copy (SR-09); tags of the stack test (SR-78).
- Specified tag lines: D26 on US-28, D30 taken off US-24/AC3 and US-28 (SR-42).
- `run.sh ui` ends with 2 when the times are missing (SR-32).
- The screen changes are not tried against a build: only the api mode was run.

Limits that stay:

- US-19/AC9: the stand-in for Claude Code writes no settings file, so it shows only that Werf itself changes nothing.
- corner_run4 "from the version before" is `@wip`: D29 does not name the three state files that had no version.
- US-14/AC8 (more states than the four toolbar buttons): colour against shape is looked at by the owner (build profile).

## Criteria of US-24 to US-34

`@ui` means the specified scenario runs once step 60 has written its steps. `@manual` is left out by the build profile.

| Story | @ui | @ui @wip @manual |
|---|---|---|
| US-24 | AC1 to AC25 | - |
| US-25 | AC1 to AC14 | - |
| US-26 | AC1 to AC13 | - |
| US-27 | AC1 to AC16 | - |
| US-28 | AC1 to AC8 | - |
| US-29 | AC1 to AC21 | - |
| US-30 | AC1 to AC10 | - |
| US-31 | AC1 to AC11 | - |
| US-32 | AC1 to AC10 | - |
| US-33 | AC3 to AC6, AC8 to AC9 | AC1 to AC2, AC7 |
| US-34 | AC1 to AC18 | - |

The manual ones are US-33/AC1 (idle load over time), AC2 (an hour with a connection monitor) and AC7 (a person
without a manual). US-27/AC9, AC10 and US-34/AC7 run with the stand-ins of 5.9; a person also does them once.

## Decisions

| Decision | Scenarios |
|---|---|
| D26 folding sections | US-28/AC1, AC2 (tagged), AC3, AC4, AC6 to AC8 |
| D29 open points of the design review (P4 to P6) | P4: corner_run4 (moves.jsonl) and corner_run4_ui "The state file <file> holds a version". P5 (no looking once a second): not visible from outside, no scenario; corner_run4_ui checks that outside changes still show in icons and columns. P6: corner_run4_ui "Widening access writes a security line". P7 (no fixed colours): only through US-32/AC2, AC5, AC9 |
| D30 phase 3 in one build | US-34 (workspaces with files, apps, web pages), US-31/AC5 (Cmd-Z and tags), US-24/AC15 and corner_run4_ui (SVG drawn by Werf), corner_run4 (workspaces.json) |
| D1 to D25, D27, D28, FD, E, Q | as below, unchanged. D23 (Werf Practice) is not built |

## Quality targets of phase 3 (ARCHITECTURE section 7)

| Target | Test |
|---|---|
| First preview 500 ms | app_times "The first preview of a <file>", US-24/AC14 |
| Switch the view 500 ms | app_times "Switch the view", US-29/AC17 |
| Grouping 20,000 items within 1 s | app_times "Arrange", US-30/AC10 |
| Arrow key held over 1,000 photos | app_times "Holding the down arrow", US-24/AC21 |
| Scrolling 20,000 photos, memory | app_times "Scrolling", US-29/AC19 |
| Idle CPU and memory; 0 connections over an hour | US-33/AC1, AC2 by hand; counting server in US-24/AC15, US-25/AC4 and corner_run4_ui |
| Contrast 4.5 to 1 | US-32/AC5, AC6 |
| Labels | US-33/AC3, corner_run4_ui VoiceOver outline |

`run.sh load` holds no new test: every new time needs the running app (`run.sh ui` runs app_times).

## Rules, run 4

NAT-06, NAT-07, NAT-16: corner_run4, corner_run4_ui (outside writers), US-24/AC19, AC20. NAT-08: counting server,
US-27/AC13, AC16. NAT-11: US-33/AC6. NAT-18: damaged and hostile files (US-24/AC25, US-25, US-34/AC15, AC17).

## Assumptions of run 4

- `data check` names a newer file by its name (as run 3 assumed for stack.json). It exits 0 on a good folder.
- The data entries written by corner_run4 follow 5.3. The fields of the old entries are kept small.
- A settings change that widens access logs `permissionGiven`; 5.3 names the code but not which change gives which.
- "A state file holds a version" means an integer field `version`, as in the journal and moves.jsonl.

## Findings for the specification (run 4)

- US-24/AC6 changes what US-16/AC8 starts from ("the lower area has one half"). Kept as written.
- D30 says Cmd-Z undoes setting a tag, but 5.8 has no tag action, so the core rule cannot be tested without the window.
- The build profile speaks of P4 to P7 of a design review that is not in the input. The three state files without a
  version are not named.
- US-33/AC8 waits up to a minute in real time; the profile limits waits to 5 s and exempts only US-3 and US-12.
  Step 60 may need to poll.

# Coverage (run 3)

Run 3 is build phase 2 and extends the suite of run 2c. All stories US-1 to US-22 are in scope.
The sections below "Run 2 coverage" are unchanged and still hold for US-1 to US-14.

## What run 3 adds

| What | Why |
|---|---|
| features/specified/US-15 to US-22: copied unchanged, only tag lines added | BDD-04 |
| features/corner_run3.feature, steps/run3.py, lib/appbundle.py | what can be seen without a window: WerfLink (hook and MCP), the plugin and the helper in both bundles, the names of 5.9 of phase 2, the icon, data check on stack.json and permissions.json |
| features/corner_run3_ui.feature | keys in a terminal (NAVIGATION 5), D27, 6.10; `@ui` |
| load/features/app_times.feature: 2 scenarios added at the end | section 7, phase 2 |
| steps/zz_ui_run3_w1..w5.py, load/features/steps/zz_load_run3_w1.py | step 60: the screen steps of run 3 (see "Step 60, run 3") |
| steps/zzz_placeholders_run3.py (both step folders) | only texts of `@manual` scenarios are still unmatched there |
| lib/standin.py, lib/ui3.py, support/claude_standin.py, lib/PHASE2_NOTES.md | the stand-in for Claude Code (5.9) and the phase 2 screen helpers |
| lib/texts.json | the texts of step 4 with those of phase 2 (no old text changed) |

**No scenario or step of run 2c was changed.** No decision of step 30 changed an old scenario.

New specified criteria: automated 2, `@ui` 144, `@ui @wip @manual` 7.
Phase 2 is mostly screens. The test program of 5.8 has no command for it.

| Criterion | Specified scenario | Note |
|---|---|---|
| US-15/AC1 | @ui | app scenario, step 60 |
| US-15/AC2 | @ui | app scenario, step 60 |
| US-15/AC3 | @ui | app scenario, step 60 |
| US-15/AC4 | @ui | app scenario, step 60 |
| US-15/AC5 | @ui | app scenario, step 60 |
| US-15/AC6 | @ui | app scenario, step 60 |
| US-15/AC7 | @ui | app scenario, step 60 |
| US-15/AC8 | @ui | app scenario, step 60 |
| US-15/AC9 | @ui | app scenario, step 60 |
| US-15/AC10 | @ui | app scenario, step 60 |
| US-15/AC11 | @ui | app scenario, step 60 |
| US-15/AC12 | @ui | app scenario, step 60 |
| US-15/AC13 | @ui | app scenario, step 60 |
| US-15/AC14 | @ui | app scenario, step 60 |
| US-15/AC15 | @ui | app scenario, step 60 |
| US-15/AC16 | @ui | app scenario, step 60 |
| US-15/AC17 | @ui | app scenario, step 60 |
| US-15/AC18 | @ui | app scenario, step 60 |
| US-15/AC19 | @ui | app scenario, step 60 |
| US-15/AC20 | @ui | app scenario, step 60 |
| US-16/AC1 | @ui | app scenario, step 60 |
| US-16/AC2 | @ui | app scenario, step 60 |
| US-16/AC3 | @ui | app scenario, step 60 |
| US-16/AC4 | @ui | app scenario, step 60 |
| US-16/AC5 | @ui | app scenario, step 60 |
| US-16/AC6 | @ui | app scenario, step 60 |
| US-16/AC7 | @ui | app scenario, step 60 |
| US-16/AC8 | @ui | app scenario, step 60 |
| US-16/AC9 | @ui | app scenario, step 60 |
| US-16/AC10 | @ui | app scenario, step 60 |
| US-16/AC11 | @ui | app scenario, step 60 |
| US-16/AC12 | @ui | app scenario, step 60 |
| US-16/AC13 | @ui | app scenario, step 60 |
| US-16/AC14 | @ui | app scenario, step 60 |
| US-16/AC15 | @ui | app scenario, step 60 |
| US-16/AC16 | @ui | app scenario, step 60 |
| US-16/AC17 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-16/AC18 | @ui | app scenario, step 60 |
| US-16/AC19 | @ui | app scenario, step 60 |
| US-16/AC20 | @ui | app scenario, step 60 |
| US-16/AC21 | @ui | app scenario, step 60 |
| US-16/AC22 | @ui | app scenario, step 60 |
| US-16/AC23 | @ui | app scenario, step 60 |
| US-16/AC24 | @ui | app scenario, step 60 |
| US-16/AC25 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-17/AC1 | @ui | app scenario, step 60 |
| US-17/AC2 | @ui | app scenario, step 60 |
| US-17/AC3 | @ui | app scenario, step 60 |
| US-17/AC4 | @ui | app scenario, step 60 |
| US-17/AC5 | @ui | app scenario, step 60 |
| US-17/AC6 | @ui | app scenario, step 60 |
| US-17/AC7 | @ui | app scenario, step 60 |
| US-17/AC8 | @ui | app scenario, step 60 |
| US-17/AC9 | @ui | app scenario, step 60 |
| US-17/AC10 | @ui | app scenario, step 60 |
| US-17/AC11 | @ui | app scenario, step 60 |
| US-17/AC12 | @ui | app scenario, step 60 |
| US-17/AC13 | @ui | app scenario, step 60 |
| US-17/AC14 | @ui | app scenario, step 60 |
| US-17/AC15 | @ui | app scenario, step 60 |
| US-17/AC16 | @ui | app scenario, step 60 |
| US-18/AC1 | @ui | app scenario, step 60 |
| US-18/AC2 | @ui | app scenario, step 60 |
| US-18/AC3 | @ui | app scenario, step 60 |
| US-18/AC4 | @ui | app scenario, step 60 |
| US-18/AC5 | @ui | app scenario, step 60 |
| US-18/AC6 | @ui | app scenario, step 60 |
| US-18/AC7 | @ui | app scenario, step 60 |
| US-18/AC8 | @ui | app scenario, step 60 |
| US-18/AC9 | @ui | app scenario, step 60 |
| US-18/AC10 | @ui | app scenario, step 60 |
| US-18/AC11 | @ui | app scenario, step 60 |
| US-18/AC12 | @ui | app scenario, step 60 |
| US-19/AC1 | @ui | app scenario, step 60 |
| US-19/AC2 | @ui | app scenario, step 60 |
| US-19/AC3 | @ui | app scenario, step 60 |
| US-19/AC4 | @ui | app scenario, step 60 |
| US-19/AC5 | @ui | app scenario, step 60 |
| US-19/AC6 | @ui | app scenario, step 60 |
| US-19/AC7 | @ui | app scenario, step 60 |
| US-19/AC8 | @ui | app scenario, step 60 |
| US-19/AC9 | @ui | app scenario, step 60 |
| US-19/AC10 | @ui | app scenario, step 60 |
| US-19/AC11 | @ui | app scenario, step 60 |
| US-19/AC12 | @ui | app scenario, step 60 |
| US-19/AC13 | @ui | app scenario, step 60 |
| US-19/AC14 | @ui | app scenario, step 60 |
| US-19/AC15 | @ui | app scenario, step 60 |
| US-19/AC16 | @ui | app scenario, step 60 |
| US-19/AC17 | @ui | app scenario, step 60 |
| US-19/AC18 | @ui | app scenario, step 60 |
| US-19/AC19 | @ui | app scenario, step 60 |
| US-19/AC20 | @ui | app scenario, step 60 |
| US-20/AC1 | @ui | app scenario, step 60 |
| US-20/AC2 | @ui | app scenario, step 60 |
| US-20/AC3 | @ui | app scenario, step 60 |
| US-20/AC4 | @ui | app scenario, step 60 |
| US-20/AC5 | @ui | app scenario, step 60 |
| US-20/AC6 | @ui | app scenario, step 60 |
| US-20/AC7 | @ui | app scenario, step 60 |
| US-20/AC8 | @ui | app scenario, step 60 |
| US-20/AC9 | @ui | app scenario, step 60 |
| US-20/AC10 | @ui | app scenario, step 60 |
| US-20/AC11 | @ui | app scenario, step 60 |
| US-20/AC12 | @ui | app scenario, step 60 |
| US-20/AC13 | automated | WerfLink of WerfTest.app, without the app (corner_run3 adds cases) |
| US-20/AC14 | @ui | app scenario, step 60 |
| US-20/AC15 | @ui | app scenario, step 60 |
| US-20/AC16 | @ui | app scenario, step 60 |
| US-20/AC17 | @ui | app scenario, step 60 |
| US-20/AC18 | @ui | app scenario, step 60 |
| US-20/AC19 | @ui | app scenario, step 60 |
| US-20/AC20 | @ui | app scenario, step 60 |
| US-20/AC21 | @ui | app scenario, step 60 |
| US-20/AC22 | @ui | app scenario, step 60 |
| US-20/AC23 | @ui | app scenario, step 60 |
| US-20/AC24 | @ui | app scenario, step 60 |
| US-20/AC25 | @ui | app scenario, step 60 |
| US-21/AC1 | @ui | app scenario, step 60 |
| US-21/AC2 | @ui | app scenario, step 60 |
| US-21/AC3 | @ui | app scenario, step 60 |
| US-21/AC4 | @ui | app scenario, step 60 |
| US-21/AC5 | @ui | app scenario, step 60 |
| US-21/AC6 | @ui | app scenario, step 60 |
| US-21/AC7 | @ui | app scenario, step 60 |
| US-21/AC8 | @ui | app scenario, step 60 |
| US-21/AC9 | @ui | app scenario, step 60 |
| US-21/AC10 | @ui | app scenario, step 60 |
| US-21/AC11 | @ui | app scenario, step 60 |
| US-21/AC12 | @ui | app scenario, step 60 |
| US-21/AC13 | @ui | app scenario, step 60 |
| US-21/AC14 | @ui | app scenario, step 60 |
| US-21/AC15 | @ui | app scenario, step 60 |
| US-21/AC16 | @ui | app scenario, step 60 |
| US-21/AC17 | @ui | app scenario, step 60 |
| US-21/AC18 | automated | WerfLink of WerfTest.app, without the app (corner_run3 adds cases) |
| US-21/AC19 | @ui | app scenario, step 60 |
| US-21/AC20 | @ui | app scenario, step 60 |
| US-21/AC21 | @ui | app scenario, step 60 |
| US-21/AC22 | @ui | app scenario, step 60 |
| US-21/AC23 | @ui | app scenario, step 60 |
| US-22/AC1 | @ui | app scenario, step 60 |
| US-22/AC2 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-22/AC3 | @ui | app scenario, step 60 |
| US-22/AC4 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-22/AC5 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-22/AC6 | @ui | app scenario, step 60 |
| US-22/AC7 | @ui | app scenario, step 60 |
| US-22/AC8 | @ui @wip @manual | left out by the build profile: a person or a real service |
| US-22/AC9 | @ui | app scenario, step 60 |
| US-22/AC10 | @ui | app scenario, step 60 |
| US-22/AC11 | @ui | app scenario, step 60 |
| US-22/AC12 | @ui @wip @manual | left out by the build profile: a person or a real service |

Also from the API side: US-20/AC11 (the seven tools and a refusal; corner_run3), US-22/AC10 (data check; corner_run3),
US-22/AC8 (the icon file in both bundles; the Dock itself is by hand).

## Decisions of run 3

| Decision | Scenarios |
|---|---|
| D23 | Werf Practice: not built in this run. No scenario. |
| D24 | corner_run3: both apps carry the icon (byte for byte the .icns of the input). US-22/AC8 by hand. |
| D25 | Tags `@D25` in US-15, 16, 18, 19, 20; corner_run3: realInput and signedAs are not in Werf.app. Zip waits for phase 4: no scenario. |
| D26 | Folding sections: phase 3. No scenario. |
| D27 | Tags `@D27`; corner_run3_ui: paths in quotes, no paste into another program, permission taken back; corner_run3: helper and plugin formats. The six boat pictures: US-15/AC11 (`@ui`), the pictures are looked at by a person. |

FD, E and Q decisions of step 30 are unchanged; see below. E3 now also covers WerfLink: the suite starts the helper
of WerfTest.app only.

## Quality targets of phase 2 (ARCHITECTURE section 7)

| Target | Test |
|---|---|
| Delay before a command of Claude: 1 s for 19 of 20, never above 2 s | app_times.feature (`@ui`, step 60), US-21/AC23; a hung Werf: US-21/AC18 |
| Capacity: stack of 200 | app_times.feature (`@ui`), US-15/AC20 |
| Change of state of sessions within 5 s | US-18/AC2, AC3 (`@ui`) |
| Idle CPU and memory with a terminal and a Claude tab | US-22/AC4, by hand |
| 0 network connections | US-22/AC5, by hand |
| No names or paths in the log | US-22/AC6, AC9 (`@ui`) |
| Usability, accessibility | US-22/AC12 by hand; AC7, AC11 (`@ui`) |

`run.sh load` holds no new test: every new time needs the running app.

## Rules, run 3

NAT-18: hook input that is unknown, broken or empty (corner_run3). NAT-16 and NAT-07: newer stack.json, half written
permissions.json. NAT-11: US-22/AC6, AC9. NAT-09: US-18/AC6, AC10, US-21/AC12, AC22 (`@ui`).

## Assumptions of run 3

- WerfLink of the test build is run with `WERF_TEST_FOLDER` and `HOME` in a short temporary folder under /tmp.
  "Werf is not running" is that folder without a socket. "Werf does not answer" is a socket that accepts and never
  replies.
- The MCP server speaks one JSON-RPC message per line and accepts protocol version 2025-06-18.
- "At most 2 seconds" is checked as 2.5 s per hook call, to allow for the start of the program.
- A hook entry in `hooks.json` has `command` with "WerfLink" and `args` with "hook"; `.mcp.json` the same with "mcp".
- The icon is found through `CFBundleIconFile` in `Contents/Resources`.
- `data check` also reads `stack.json` and `permissions.json` and names them.

## Findings for the specification (run 3)

- 5.4 does not say which refusal wins for an unknown tool while Werf is not running (`ans.noTool` or `ans.notRunning`);
  both are accepted.
- 5.8 does not say what `data check` prints for `stack.json` and `permissions.json`.
- US-20/AC9 says "stack" where the glossary and the other scenarios say "boat". Kept as written.
- Every other criterion of phase 2 needs the window: `werfcore-test` has no command for the stack, the changes or
  the refusals of a session plan, so the core rules of 6.1 rule 6 and 6.10 cannot be tested without the app.

---

# Run 2 coverage

Run 2 has all stories US-1 to US-14 in scope. This suite (step 45) tests through `werfcore-test`, the data files
and the built bundles. Step 60 added the app scenarios (`@ui`, `@a11y`): they drive WerfTest.app through
`support/macax.py` and the contract of ARCHITECTURE 5.9 (`run.sh ui`). See "Step 60" below.

Specified criteria: automated 109, `@ui` 145, `@ui @wip @manual` 8, `@wip` 1.

## Changes to the run 1 suite

| What | Why |
|---|---|
| features/specified/: synced with the input. New: US-3/AC24, US-7/AC23, US-9/AC21, US-9/AC22 | D22 |
| Tag lines of features/specified/ only: `@ui @wip` became `@ui`; `@wip` "story not in scope" became `@ui`; the left-out criteria became `@ui @wip @manual`; US-14/AC11 has no tag (automated) | scope of run 2. No specified step text changed |
| US-7/AC14, US-8/AC7, AC11, AC13, US-11/AC8: `@wip` became `@ui` | the app gives sleep and wake, the queue, the quit question and the empty dialog |
| corner_files "A disk that cannot keep rights ...": now "rights are not named"; the last step changed | D22, FD11 |
| steps of "Recovery with nothing to do changes nothing": the baseline is taken before `recover`, not at the start of the scenario (scenario text unchanged) | mistake in the test (build profile, scope.notes) |
| `run.sh api` also leaves out `@ui`; `run.sh ui` runs the app scenarios (step 60); a copied `.venv` is made anew | run 2 |
| New: corner_run2.feature, steps/run2.py, steps/app_build.py, load/features/app_times.feature | D22, E3, D1, Q2 |

## Criteria

| Criterion | Specified scenario | Note |
|---|---|---|
| US-1/AC1 | @ui | app: automated |
| US-1/AC2 | automated | panes are not observable: showGhosts false is checked |
| US-1/AC3 | automated |  |
| US-1/AC4 | automated |  |
| US-1/AC5 | automated |  |
| US-1/AC6 | automated |  |
| US-1/AC7 | automated |  |
| US-1/AC8 | @ui | app: automated |
| US-1/AC9 | @ui | app: automated |
| US-1/AC10 | @ui | app: automated |
| US-1/AC11 | automated |  |
| US-1/AC12 | @ui | app: automated |
| US-1/AC13 | automated |  |
| US-2/AC1 | @ui | app: automated |
| US-2/AC2 | @ui | app: automated |
| US-2/AC3 | @ui | app: automated |
| US-2/AC4 | @ui | app: automated |
| US-2/AC5 | @ui | app: automated |
| US-2/AC6 | @ui | app: automated |
| US-2/AC7 | @ui | app: automated |
| US-2/AC8 | @ui | app: automated |
| US-2/AC9 | @ui | app: automated |
| US-2/AC10 | @ui | app: automated |
| US-2/AC11 | @ui | app: automated |
| US-2/AC12 | @ui | app: automated |
| US-2/AC13 | @ui | app: automated |
| US-2/AC14 | @ui | app: automated |
| US-2/AC15 | @ui | app: automated |
| US-2/AC16 | @ui | app: automated |
| US-2/AC17 | @ui | app: automated |
| US-3/AC1 | @ui | app: automated |
| US-3/AC2 | @ui | app: automated |
| US-3/AC3 | @ui | app: automated |
| US-3/AC4 | @ui | app: automated |
| US-3/AC5 | @ui | app: automated |
| US-3/AC6 | @ui | app: automated |
| US-3/AC7 | @ui | app: automated |
| US-3/AC8 | @ui | app: automated |
| US-3/AC9 | @ui | app: automated |
| US-3/AC10 | @ui | app: automated |
| US-3/AC11 | @ui | app: automated |
| US-3/AC12 | @ui | app: automated |
| US-3/AC13 | @ui | app: automated |
| US-3/AC14 | @ui | app: automated |
| US-3/AC15 | @ui | app: automated |
| US-3/AC16 | @ui | app, by a double click; corner_app.feature opens the same folder by its path (fails on this build) |
| US-3/AC17 | @ui | app: automated |
| US-3/AC18 | @ui | app: automated |
| US-3/AC19 | @ui | app: automated |
| US-3/AC20 | @ui | app: automated |
| US-3/AC21 | @ui | app: automated |
| US-3/AC22 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-3/AC23 | @ui | app: automated |
| US-3/AC24 | @ui | app: automated |
| US-4/AC1 | @ui | app: automated |
| US-4/AC2 | @ui | app: automated |
| US-4/AC3 | @ui | app: automated |
| US-4/AC4 | @ui | app: automated |
| US-4/AC5 | @ui | app: automated |
| US-4/AC6 | @ui | app: automated |
| US-4/AC7 | @ui | app: automated |
| US-4/AC8 | @ui | app: automated |
| US-4/AC9 | @ui | app: automated |
| US-4/AC10 | @ui | app: automated |
| US-4/AC11 | @ui | app: automated |
| US-4/AC12 | @ui | app: automated |
| US-4/AC13 | @ui | app: automated |
| US-4/AC14 | @ui | app: automated |
| US-4/AC15 | @ui | app: automated |
| US-4/AC16 | @ui | app: automated |
| US-5/AC1 | @ui | app: automated |
| US-5/AC2 | @ui | app: automated |
| US-5/AC3 | @ui | app: automated |
| US-5/AC4 | @ui | app: automated |
| US-5/AC5 | @ui | app: automated |
| US-5/AC6 | @ui | app: automated |
| US-5/AC7 | @ui | app: automated |
| US-5/AC8 | @ui | app: automated |
| US-5/AC9 | @ui | app: automated |
| US-5/AC10 | @ui | app: automated |
| US-5/AC11 | @ui | app: automated |
| US-5/AC12 | @ui | app: automated |
| US-5/AC13 | @ui | app: automated |
| US-5/AC14 | @ui | app: automated |
| US-5/AC15 | @ui | app: automated |
| US-5/AC16 | @ui | app: automated |
| US-5/AC17 | @ui | app: automated |
| US-5/AC18 | @ui | app: automated |
| US-5/AC19 | @ui | app: automated |
| US-5/AC20 | @ui | app: automated |
| US-6/AC1 | automated |  |
| US-6/AC2 | automated |  |
| US-6/AC3 | automated |  |
| US-6/AC4 | automated |  |
| US-6/AC5 | automated |  |
| US-6/AC6 | automated |  |
| US-6/AC7 | automated |  |
| US-6/AC8 | automated |  |
| US-6/AC9 | automated |  |
| US-6/AC10 | automated |  |
| US-6/AC11 | automated |  |
| US-6/AC12 | automated |  |
| US-6/AC13 | automated |  |
| US-6/AC14 | automated |  |
| US-6/AC15 | automated |  |
| US-6/AC16 | automated | the 'changed' mark is the fingerprint plus the skip reason changedSince |
| US-6/AC17 | automated |  |
| US-6/AC18 | @ui | app: automated |
| US-6/AC19 | automated | marks and layout are the window: facts in the plan are checked |
| US-6/AC20 | automated |  |
| US-6/AC21 | @ui | app: automated |
| US-6/AC22 | @ui | app: automated |
| US-6/AC23 | automated | lighting up is the window |
| US-6/AC24 | automated |  |
| US-6/AC25 | automated |  |
| US-6/AC26 | @ui | app: automated |
| US-6/AC27 | automated |  |
| US-6/AC28 | automated |  |
| US-6/AC29 | automated | the reason code is checked only when the whole plan is refused: 5.8 has no field for why; AC28 also requires the `noTrash` warning |
| US-7/AC1 | automated |  |
| US-7/AC2 | automated |  |
| US-7/AC3 | automated |  |
| US-7/AC4 | automated |  |
| US-7/AC5 | automated |  |
| US-7/AC6 | automated |  |
| US-7/AC7 | automated |  |
| US-7/AC8 | automated |  |
| US-7/AC9 | automated |  |
| US-7/AC10 | automated |  |
| US-7/AC11 | automated |  |
| US-7/AC12 | automated |  |
| US-7/AC13 | automated |  |
| US-7/AC14 | @ui | app: automated |
| US-7/AC15 | @wip | coverage, mutation score and concurrency are build measures, not black box |
| US-7/AC16 | automated |  |
| US-7/AC17 | automated |  |
| US-7/AC18 | automated |  |
| US-7/AC19 | automated | memory storage has no door in the test program: the same rule is run with --cannot-keep tags on a disk |
| US-7/AC20 | automated |  |
| US-7/AC21 | automated |  |
| US-7/AC22 | automated |  |
| US-7/AC23 | automated |  |
| US-8/AC1 | @ui | app: automated |
| US-8/AC2 | automated | the button is the window: pause is checked. 5.8 does not say when a progress line is printed, so only its fields are checked when one is printed |
| US-8/AC3 | automated |  |
| US-8/AC4 | @ui | app: automated |
| US-8/AC5 | @ui | app: automated |
| US-8/AC6 | @ui | app: automated |
| US-8/AC7 | @ui | app: automated |
| US-8/AC8 | automated |  |
| US-8/AC9 | @ui | app: automated |
| US-8/AC10 | automated |  |
| US-8/AC11 | @ui | app: automated |
| US-8/AC12 | @ui | app: automated |
| US-8/AC13 | @ui | app: automated |
| US-8/AC14 | automated |  |
| US-8/AC15 | automated |  |
| US-8/AC16 | automated |  |
| US-8/AC17 | @ui | app: automated |
| US-8/AC18 | @ui | app: automated |
| US-8/AC19 | @ui | app: automated |
| US-9/AC1 | automated |  |
| US-9/AC2 | automated |  |
| US-9/AC3 | automated |  |
| US-9/AC4 | automated |  |
| US-9/AC5 | automated |  |
| US-9/AC6 | automated |  |
| US-9/AC7 | automated |  |
| US-9/AC8 | automated | selection in a pane is the window |
| US-9/AC9 | automated |  |
| US-9/AC10 | automated |  |
| US-9/AC11 | automated |  |
| US-9/AC12 | automated |  |
| US-9/AC13 | automated |  |
| US-9/AC14 | automated |  |
| US-9/AC15 | @ui | app: automated |
| US-9/AC16 | automated |  |
| US-9/AC17 | automated |  |
| US-9/AC18 | automated |  |
| US-9/AC19 | automated |  |
| US-9/AC20 | automated |  |
| US-9/AC21 | automated |  |
| US-9/AC22 | automated |  |
| US-10/AC1 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-10/AC2 | @ui | app: automated |
| US-10/AC3 | automated |  |
| US-10/AC4 | automated |  |
| US-10/AC5 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-10/AC6 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-10/AC7 | @ui | app: automated |
| US-10/AC8 | @ui | app: automated |
| US-10/AC9 | @ui | app: automated |
| US-10/AC10 | automated |  |
| US-10/AC11 | @ui | app: automated |
| US-10/AC12 | automated |  |
| US-10/AC13 | @ui | app: automated |
| US-10/AC14 | automated |  |
| US-10/AC15 | @ui | app: automated |
| US-11/AC1 | automated |  |
| US-11/AC2 | automated | the question is the window: deleteNow without confirm is refused |
| US-11/AC3 | automated |  |
| US-11/AC4 | automated | menu and wording are the window |
| US-11/AC5 | automated |  |
| US-11/AC6 | automated | wording is the window: refusal without --confirm and sizes in `trash list` |
| US-11/AC7 | automated |  |
| US-11/AC8 | @ui | app: automated |
| US-11/AC9 | automated |  |
| US-11/AC10 | automated |  |
| US-11/AC11 | automated |  |
| US-11/AC12 | automated |  |
| US-11/AC13 | automated |  |
| US-11/AC14 | automated |  |
| US-12/AC1 | @ui | app: automated |
| US-12/AC2 | @ui | app: automated |
| US-12/AC3 | @ui | app: automated |
| US-12/AC4 | @ui | app: automated |
| US-12/AC5 | @ui | app: automated |
| US-12/AC6 | @ui | app: automated |
| US-12/AC7 | @ui | app: automated |
| US-12/AC8 | @ui | app: automated |
| US-12/AC9 | @ui | app: automated |
| US-12/AC10 | @ui | app: automated |
| US-12/AC11 | @ui | app: automated |
| US-12/AC12 | @ui | app: automated |
| US-12/AC13 | @ui | app: automated |
| US-12/AC14 | @ui | app: automated |
| US-12/AC15 | @ui | app: automated |
| US-12/AC16 | @ui | app: automated |
| US-13/AC1 | automated | typing the name is the window |
| US-13/AC2 | automated |  |
| US-13/AC3 | @ui | app: automated |
| US-13/AC4 | @ui | app: automated |
| US-13/AC5 | @ui | app: automated |
| US-13/AC6 | @ui | app: automated |
| US-13/AC7 | automated |  |
| US-13/AC8 | automated |  |
| US-13/AC9 | @ui | app: automated |
| US-13/AC10 | automated |  |
| US-13/AC11 | @ui | app: automated |
| US-13/AC12 | automated |  |
| US-13/AC13 | @ui | app: automated |
| US-13/AC14 | automated |  |
| US-13/AC15 | @ui | app: automated |
| US-13/AC16 | @ui | app: automated |
| US-13/AC17 | @ui | app: automated |
| US-13/AC18 | automated |  |
| US-13/AC19 | @ui | app: automated |
| US-13/AC20 | @ui | app: automated |
| US-14/AC1 | @ui | app: automated |
| US-14/AC2 | @ui | app: automated |
| US-14/AC3 | @ui | app: automated |
| US-14/AC4 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-14/AC5 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-14/AC6 | @ui | app: automated |
| US-14/AC7 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-14/AC8 | @ui | app: labels and on/off values; 'shape or text' is looked at by the owner |
| US-14/AC9 | @ui @wip @manual | left out by the build profile (E4): checked by hand with the owner |
| US-14/AC10 | @ui | app: automated |
| US-14/AC11 | automated | reads both bundles (Info.plist, codesign); starts nothing |
| US-14/AC12 | @ui | app: automated |
| US-14/AC13 | @ui | app: automated |
| US-14/AC14 | @ui | app: automated |
| US-14/AC15 | @ui | app: automated |

## Decisions

| Decision | Scenarios |
|---|---|
| D1 | corner_run2: outside the sandbox, hardened runtime (bundle check). |
| D2 | US-11/AC6, AC7 (confirmation of empty). The dialog: US-11 `@ui`. |
| D3 | Claude parts: not built in phase 1. |
| D4 | No plugins: nothing to observe. |
| D5 | No batch rename screen: nothing to observe. |
| D6 | Choices for later phases and ADR-002: no package in phase 1, a build check. |
| D7 | Spotlight search: US-2 `@ui`. |
| D8 | Quit: US-8/AC7 (`@ui`), US-8/AC8 (automated, engine side). |
| D9 | Ask Claude: not built in phase 1. |
| D10 | Drop on a place: US-1. Sort order: US-3 `@ui`. |
| D11 | Recent moves (US-9, automated), drag with other apps (US-10, `@ui`), places and sidebar (US-5, `@ui`). |
| D12 | Sessions: not built in phase 1. |
| D13 | US-4/AC1 to AC3, `@ui`. |
| D14 | Sidebar sections: US-5/AC11, AC12 `@ui`. Compare button: phase 2. |
| D15 | Compare facts: US-6/AC19. Quick Look: US-2 `@ui`. |
| D16 | corner_files: Move or copy by key, origin and disk; corner_files: A cut and paste to another disk moves; US-6: US-6 AC3 (main); US-6: US-6 AC4 (main); US-6: US-6 AC23 (main); US-6: US-6 AC24 (main); US-6: US-6 AC25 (main). Drag keys and copy/paste. |
| D17 | Phase 0 fallbacks: network disk as FD10. |
| D18 | US-3/AC23, `@ui`. Second keys: US-12 `@ui`. |
| D19 | Trash picture: a picture, looked at by a person. |
| D20 | US-4/AC15, AC16, US-8 notices, US-12: `@ui`. |
| D21 | corner_files: A folder replaces a file, and the file goes to the Trash; corner_files: A file replaces a folder, and the folder goes to the Trash; corner_files: A disk that cannot keep rights gets the file, and rights are not named; US-6: US-6 AC27 (corner); US-6: US-6 AC28 (corner); US-6: US-6 AC29 (corner); US-7: US-7 AC19 (corner); US-7: US-7 AC22 (corner); US-9: US-9 AC20 (corner); corner_files: Undo of a replace with a folder brings both trees back |
| D22 | US-3/AC24 (`@ui`), US-7/AC23, US-9/AC21, AC22; corner_run2 (nested merge undo, undo of a copy, `._` in Trash and merge); corner_files (rights not named). |
| FD1 | corner_cli: --help works on every command; corner_cli: A plan has the named fields and changes nothing; corner_cli: A result has the named fields; corner_files: Move or copy by key, origin and disk |
| FD2 | Scenarios tagged `@FD2` in specified/ and corner_files (undo, two runs in one session); US-7/AC7, AC4, AC5, US-9 and US-8 use `session` and `pauseAt`. |
| FD3 | corner_cli: The calls of a trace are numbered from 1 and have the named kinds; corner_cli: A point that does not exist is wrong use and nothing runs; corner_cli: A stop before the first call leaves everything as it was; corner_cli: Recovery with nothing to do changes nothing; US-7: US-7 AC2 (main); US-7: US-7 AC3 (main); US-7: US-7 AC21 (corner) |
| FD4 | corner_files: Each disk has its own Trash; corner_files: A replace on a disk without a Trash warns, replaces and leaves nothing behind; US-11: US-11 AC4 (main); US-6: US-6 AC28 (corner); US-6: US-6 AC13 (main); corner_files: A confirmed empty removes the items of every disk |
| FD5 | corner_files: A folder replaces a file, and the file goes to the Trash; corner_files: A file replaces a folder, and the folder goes to the Trash; US-6: US-6 AC27 (corner); US-6: US-6 AC28 (corner); US-6: US-6 AC29 (corner); corner_files: Undo of a replace with a folder brings both trees back |
| FD6 | corner_data: After a recovery no journal is left; US-7: US-7 AC3 (main); US-7: US-7 AC10 (corner); US-7: US-7 AC20 (corner). Also US-7/AC3 and AC10. The temporary names .werf-* are checked; journal line contents are not. |
| FD7 | corner_files: A put back that is killed at any step leaves the file at one of its two places; US-7: US-7 AC3 (main); corner_files: An undo of three items that is killed at any step is finished or taken back per item |
| FD8 | corner_files: An undo of which nothing can go back changes nothing; US-9: US-9 AC5 (main); US-9: US-9 AC20 (corner); corner_files: An undo of many items with one old place taken puts the others back |
| FD9 | corner_cli: On one APFS disk a copy is a clone; US-7: US-7 AC1 (main); US-7: US-7 AC3 (main) |
| FD10 | corner_files: A disk without a safe rename still does not overwrite a taken name; US-7: US-7 AC3 (main) |
| FD11 | corner_files: A disk that cannot keep rights gets the file, and the loss is named; US-7: US-7 AC19 (corner); US-7: US-7 AC22 (corner) |
| FD12 | corner_cli: Wrong use ends with 2 and says so on stderr; corner_cli: Paths outside the folder of --root are refused; corner_files: Skipped items end with exit code 0; corner_files: A source that does not exist is refused; corner_files: A disk that is too small ends outside a session with 1; US-11: US-11 AC10 (corner); US-7: US-7 AC5 (main); US-7: US-7 AC6 (main) |
| FD13 | US-9/AC21, AC22; corner_run2: nested folders, undo of a copy. |
| FD14 | The run 1 suite, unchanged but for D22. |
| E1 | US-7: US-7 AC3 (main); US-7: US-7 AC20 (corner). Harness: disk images made once, copied per scenario, always detached. |
| E2 | corner_cli: The calls of a trace are numbered from 1 and have the named kinds; US-7: US-7 AC1 (main). Harness: 100 MB file made once per run. |
| E3 | corner_run2: no names of 5.9 in Werf.app, bundle id, runtime. All app scenarios drive WerfTest.app. |
| E4 | The eight criteria tagged `@manual`. |
| Q1 | load: Plan with ghost files for <count> items. load/features/load.feature (`run.sh load`). |
| Q2 | load/features/app_times.feature (`@ui`, `run.sh ui`). |

## Rules

| Rule | How |
|---|---|
| NAT-06 | stop at every step (US-7/AC3), journal cleanup, half written files (corner_data). File coordination itself is not observable. |
| NAT-07 | outside writers between plan and run, during a copy, conflict copy, half written data file and list line. |
| NAT-08 | copy with the network denied (sandbox-exec). App offline: US-14/AC6 `@ui`. |
| NAT-09 | fixed clock: 29/31 days, DST span, two time zones. App: US-7/AC14, US-14/AC12 `@ui`. |
| NAT-12 | Q1 times here; Q2 in app_times.feature; idle CPU and memory by hand (US-14/AC5). |
| NAT-13 | US-14/AC8 `@ui`; corner_a11y.feature. |
| NAT-15 | --help, exit codes, stderr, --json, stdin closed so a prompt cannot wait. |
| NAT-16 | newer version (the report of `data check` differs from that for version 1; the file is unchanged), added field in a move. Keeping unknown fields of `settings.json` is not provable here (no command of 5.8 writes it): that scenario is `@wip`, and the unchanged-file check of the newer version cannot fail for the same reason. Previous version: version 1 is the first. |
| NAT-18 | odd names, bad request, names not allowed, paths outside --root. |
| BDD-04 | features/specified/ holds all 14 files; only tag lines were added. |

## Quality targets (ARCHITECTURE section 7, phase 1)

| Target | Test |
|---|---|
| Ghost files 300 ms (10), 2 s (2,000), test program (Q1) | load/features/load.feature |
| Launch 2 s, open folder 1 s, one bar 100 ms and filter 200 ms, ghost files in the app | app_times.feature (`run.sh ui`); also US-3/AC14, AC15, US-12/AC11 |
| First preview 500 ms | no test: the preview area is not built in phase 1 |
| Switch view; delay before a command of Claude; change of state of sessions | not built in phase 1 |
| Capacity: 20,000 items, stack 200, queue 2,000, 100,000 items | app_times.feature; US-3/AC18; US-7/AC13 (content). The stack of 200 has no scenario |
| Idle CPU and memory; long use 7 days | by hand (US-14/AC5; the user) |
| Restore 10 minutes; usability | by hand (US-14/AC4, AC9) |
| 0 items lost, 0 partial files | US-7/AC3, put back sweep in corner_files |
| Outside change shown in 2 s | US-3/AC13, AC22 (`@ui`, manual) |
| Times within 1 s after sleep, zone, DST | US-14/AC12, US-7/AC14 (`@ui`), clock scenarios |
| Privacy: 0 connections; no names in the log | US-2/AC6, AC16, US-14/AC10 (`@ui`); AC7 by hand |
| Compatibility: macOS 26.0, local signature | US-14/AC11 (automated) |
| Coverage, mutation score, concurrency | build step, not in this suite |

## Limits of what a scenario proves

- "The release app holds nothing of the test build" first searches Werf.app, then runs the same search on WerfTest.app as a control. If the search cannot find a name there either (a compiler may keep a short text inside instructions), the scenario is skipped: not proven, and not passed. No decision fixes how the names must appear in a binary.
- "A disk that is too small ends outside a session with 1": ARCHITECTURE 6.2 checks the space before the start, so the run is refused at once. FD12's "a run that pauses on a full disk outside `session` is cancelled" is not covered.
- `notKept` values are not fixed by 5.8; US-7/AC19 and AC22 only ask that an entry holds "tag".

## Regressions

input/regressions/ is not present: none.

## Assumptions (where the specs leave a detail open)

- `--json` is put after the command, as the specified scenarios write it; if that is wrong use, before it. Other global options stand before the command.
- `moves list` entries are objects with an `id`; places are strings relative to --root; times are ISO 8601 UTC. Other field names are not assumed.
- `trash list` entries carry a name or path and `size` (or `bytes`) in bytes.
- A paused run prints a line holding "paused"; a refused command names its reason code on stdout or stderr.
- A source changed by another program gives `changedSince`; a locked file gives `noAccess`.
- A fingerprint is an object with the size as a value and a key holding 'mod' or 'mtime' for the date (US-6/AC19).
- A settings conflict copy is named like a Dropbox one, and `data check` prints its name.
- Plans, choices and requests are files in `<root>/requests/`, passed relative to the current folder, which is --root.
- When a `session` line is not understood or an undo is refused, the program may print no result line; the harness then waits a few seconds and quits.

- The bundle checks take `RELEASE_BUNDLE`, else `Werf.app` next to `APP_BUNDLE`.
- "Signed with the local certificate" is checked as the authority "Barry Local Code Signing" (build profile).
- An undo gives exactly one entry of its own: after a move and its undo the list has two entries.

## Findings for the specification

- 5.8 names no fields for `moves list`, `trash list`, `data check`, `progress`, `held` or state lines, and no output for a refused plan.
- 5.8 puts options before the command; the US-7 scenarios write `run --json` and `recover --json`.
- 5.8 does not say what `quit` does while a run goes on (US-8/AC7).
- US-11/AC8 cannot be tested with the test program (`trash empty` cannot name what was counted): app only.
- US-7/AC19 asks for the storage in memory, which the test program does not offer.
- US-8/AC11 asks for two lanes; 5.8 says the test program does one item at a time.
- `data check` says "newer" or "read only" for a data file of a newer version.

## Not tested, with the reason

- Keeping unknown fields of `settings.json`: no command of 5.8 writes that file, so the scenarios "unchanged" and "unknown fields kept" cannot fail on a normal build.
- Cancel of a waiting run in the queue: `{"do":"cancel"}` names no run, and at `pauseAt` the program takes only continue, pause and cancel.
- Rights 0700 and 0600 of the data folder: no command of run 1 writes it. Only the state folder is checked.

## Step 60: the app scenarios

`run.sh ui` runs `features/` with `@ui` or `@a11y`, without `@manual` and `@wip`, then
`load/features/app_times.feature`. Both go into `reports/ui.json`. It stops first when the Accessibility
permission is missing. Each scenario has its own test folder (`--test-folder`) and its own app process,
ended in `after_scenario`. `reports/ui-debug.txt` holds the screen and state of a failed scenario.

Steps: `features/steps/zz_ui_*.py`, `load/features/steps/app_times.py`. Harness: `lib/ui.py`, `lib/uisteps.py`.
Where an API step has the same text, the app's version runs in app scenarios only. `lib/texts.json` is a copy
of the texts of step 4. Controls are found by those texts and by the identifiers of 5.9.

Added: `corner_a11y.feature` (11 views without an unnamed control; 3 `@manual`), `corner_app.feature`
(a protected folder opened by its path).

### Stay `@manual`

| Scenario | Reason |
|---|---|
| US-3/AC22 | a real network disk (build profile, E4) |
| US-10/AC1, AC5, AC6 | a real browser and mail application (E4) |
| US-14/AC4, AC5, AC7, AC9 | a timed restore, idle use, an hour with a connection monitor, a person without a manual (E4) |
| Larger text | the accessibility tree does not show text size |
| Light and dark mode | the tree does not show colours or contrast |
| Nothing is told by colour alone | the tree does not show shapes, lines or weights |

No scenario is `@manual` for a missing seam or label.

### Differences between the build and the specs

| Scenario | Difference |
|---|---|
| corner_app: A protected folder opened by its path in the one bar (US-3/AC16) | After Enter the pane keeps its folder, but Werf says nothing: no `msg.noAccess`, no button. A double click on the same folder shows both (SC2, "Folder protected by macOS"). |

### How some criteria are checked

- A long copy ("5 GB", "15 seconds") is a small file held or slowed by `speed`, with the clock of `test.json`.
- US-1/AC1: "added 2 days ago" is the order in which the files are made; the older one gets the newer date modified.
- US-1/AC12: the drop needs ghost files because of a name clash (WRF-R06: a hidden pane alone does not ask for them on a drop on a place).
- US-3/AC9: the second pane is hidden first, so there is room for the added column.
- US-3/AC14, AC15, US-12/AC11: from the `time` lines of 5.9. US-12/AC11 uses 20 runs; AC15 one run each.
- US-5/AC8: "Finder's own list" is the one `test.json` gives; it stays as it was.
- US-7/AC14: the run works 2 s by the test clock; a notification would mean that the 5 minutes of sleep counted.
- US-8/AC4: the click in the Dock is a press on the Dock item.
- US-10/AC2, AC15: a real Finder window in the virtual Mac. US-10/AC8, AC9: `dragOut` of 5.9 stands for the web page.
- US-12/AC10: each action of the menus is looked up with `>` in the one bar (NAVIGATION 3); they are not all run.
- US-13/AC20: the `revealed` line of 5.9, not a Finder window.
- US-14/AC12: the list shows minutes, so "right to 1 second" is checked to the minute.
- US-14/AC14: 5.3 does not fix the fields of a place. The "sync app" copies Werf's own entry for one folder, points it at another and gives it a new id.
- US-14/AC1, AC3: 5.9 does not say how `<command>` and `<setting>` are spelled in `settings:` identifiers; the steps match a part of them (`secondPane`, `ghost`).
- Sizes are read with a comma or a point as decimal mark.

### Questions for the specification

- 5.3: what are the fields of an entry of `places.json`?
- 5.9: are `<command>` in `settings:key:<command>` and `<setting>` in `settings:<setting>` the text keys without `cmd.`, or something else?

### Accessibility result

All 11 views have no control without a name. The buttons of the window and of scroll bars (made by macOS) are
left out of the check.

## Step 60, run 3: the app scenarios of phase 2

All screen steps of US-15 to US-22, `corner_run3_ui` and the two phase 2 load scenarios are written.
`corner_a11y.feature` has a new outline with 6 views of phase 2: lower area with a terminal and a Claude tab,
boat panel, session list, changes view, fifth settings tab, notice of a plan.
No scenario moved to `@manual`. The seam of 5.9 was enough.

### Stay `@manual` in run 3 (already tagged by the story)

| Scenario | Reason |
|---|---|
| US-16/AC17, AC25 | macOS Full Disk Access needs a person |
| US-22/AC2 | a restore of a copy by a person (build profile) |
| US-22/AC4, AC5 | idle load and a connection monitor over time, by hand |
| US-22/AC8 | the picture in the Dock, by eye |
| US-22/AC12 | a person who has not read a manual |

Also by eye: US-14/AC8 "also shown by a shape or text", and the six boat pictures.

### How run 3 criteria are checked

- US-22/AC7: VoiceOver is not switched on. The tree is read: no control without a name.
- US-22/AC11: the accessibility interface shows keyboard focus only in the terminal. The test counts Next and
  Previous Area from the terminal (order of NAVIGATION) and checks the effect. This may also be a gap for VoiceOver users.
- US-22/AC6: the failed move is a run paused on a full disk; the log is read with `log show` in the VM.
- US-22/AC9: "Share log" goes through the real save panel; the saved file is read.
- US-21/AC13: the 1 GB limit is taken as 1,000,000,000 bytes.
- US-21/AC23 and the load test: only the hook call before a command is timed (section 7: "before a command").
- US-19/AC9: the stand-in writes no settings file, so this shows only that Werf itself changes nothing in `home/.claude`.
- US-19/AC8: the list of added entries is only checked to be non-empty; the specs do not give its content.
- US-16 "comes to the front": the `openedIn` line of 5.9.

### Questions for the specification (run 3)

- US-20/AC16 needs a plan step that copies. ARCHITECTURE 5.4 lists only move, rename, makeFolder and trash.
  The step sends `copy`; the build accepts it.
- What entries does "Connect Claude" list (US-19/AC8)?

### Observation, not asserted

After 20 commands that changed nothing, the version store still held about 250,000 files. ARCHITECTURE 6.6 says
those copies are thrown away.

### Results of the run in the VM (25 Dec 2026)

330 app scenarios ran: 327 passed, 3 failed. After a fix of one test, that scenario passed again on its own.

| Scenario | Class | What happens |
|---|---|---|
| US-15/AC19 | build differs from the specs | An item in a folder without write rights is reported as "it is locked by another user". The UX texts ask for `reason.noAccess`, "no access to it". |
| US-16/AC20 | intermittent, cause not known | Once, a click on the toolbar button did not hide the lower area. It passed in three other runs. |
| US-14/AC1 | test bug, fixed | The test used Option-Cmd-J as a free key. Phase 2 gives it to New Claude Tab. It now uses Option-Cmd-Y. |

Accessibility: no `@a11y` scenario found a control without a name (17 passed, 3 `@manual`: text size, light and
dark mode, colour alone). Focus: outside the terminal the accessibility interface reports only the window
(see US-22/AC11 above).

The non-UI scenarios also ran in the VM, because `lib/werf.py` now makes the suite folder under `/tmp`:
216 passed. 10 failed only because the VM copy holds no `Werf.app` (`RELEASE_BUNDLE is not set`).
`run.sh api` on the host sets it.

## Review of the suite (SR findings, step 45)

- SR-01, SR-02, SR-07: the output of `data check` and of a refused call is not fixed by 5.8 or 5.4. The steps now accept the file name or path, any word or code for "newer", a `.broken-` file, and any refusal for a bad request. SR-02 also checks that no allowance survives (default "no").
- SR-03: the hook rows have their own limit: 2 s plus 0.5 s start margin; 1 s plus 0.5 s for the end of a session (5.5). US-21/AC18 is specified; its step is 2 s plus the same margin.
- SR-06: all seven names of the finish line are searched in Werf.app. A search that cannot find them in WerfTest.app gives a skip with the text "WARNING, not proven".

### Keyboard rules of NAVIGATION 5 and their scenarios

| Rule | Scenario |
|---|---|
| Only Cmd keys and Ctrl-Tab are Werf's in a terminal; Esc, Tab, Enter, F5, F6 go to the program | corner_run3_ui "<key> in a terminal changes no file" (F5, F6); US-16/AC14, AC23 |
| Cmd-Z, Cmd-X, Cmd-D, Cmd-B and Backspace keys do nothing in a terminal | corner_run3_ui, rows Cmd-Z, Cmd-X, Cmd-D, Cmd-B, Cmd-Backspace, Backspace |
| A notice never moves the keyboard in or out of a terminal | corner_run3_ui "A notice that appears does not move the keyboard"; US-20/AC7 |
| Ghost files by a drop, Look, Launch or Put Back take the keyboard to the pane | corner_run3_ui "Ghost files that the user asked for"; US-21/AC3 |
| Cmd-C, Cmd-V, Cmd-A are for the text; Cmd-K opens the one bar | not covered: no criterion or decision gives an observable result |
| Boat, session list, panel of SC13 arrows and Enter | US-22/AC11 (keyboard only) |
| Claude tab stopped or ended: Enter presses its button | US-17/AC7, AC8 |
