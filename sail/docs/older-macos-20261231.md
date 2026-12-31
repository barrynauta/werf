# Werf on older macOS, 31 December 2026

Which macOS does Werf need? Tried on the virtual Macs of GitHub (Apple silicon), because the owner's own Mac was not in reach. The app was built with Xcode 27.3 on macOS 27.0.1 and then copied to the others.

**Answer: macOS 26.** Only the version numbers had to change.

| | macOS 15.8.3 | macOS 26.7.3 | macOS 27.0.1 |
|---|---|---|---|
| Builds with this version as the lowest | only with an older form of `posix_spawn_file_actions_addchdir` | yes | yes |
| Starts, and shows its window | yes | yes | yes |
| `smoke.sh`, with real keys and clicks | the part of the core passes; the app part could not run there | passes | passes |
| Own scenarios on the stage, of 259 | 245, before the change | 251 | 249 |
| US-24: a preview connects to nothing | **fails, 4 of 4 tries: one connection** | passes, 4 of 4 | passes, 4 of 4 |

## The scenarios that fail

- Seven fail on macOS 26 and on 27 alike: `us26_info`, `us31_tags`, `us37_names_clash_and_room`, `us39_words`, `us49_column`, `us51_a_column_that_hangs` and `us56_a_tab_that_needs_me`. The causes were not looked into. They were not compared with a run on the owner's Mac on this day.
- `us30_groups` failed on 26 only. It read the grouping before the window had its folder back. With a short wait it passes, 3 of 3, and the test now waits.
- On 27 three more failed once: `us15_collect_move_undo` and `us21_twenty_commands` passed in the three tries after that, and `us15_send_to_claude` was not tried again. `us35_many` is not steady on either; it measures time.

## Not macOS 15

A preview of a file with a link to a picture on the internet fetched something there. Werf promises that this never happens. Which kind of file does it was not looked for.

## Building

- Xcode 27.3 builds Werf. Xcode 26.6 and 26.3 do not: they stop in `OperationQueue.swift`.
- The package manager notes the lowest version also as the version the app is made for. `stack.sh` now says both, 26.0 and 27.0, so that macOS 27 treats Werf as before (ADR-003).

## Not tested

A signature with a real certificate, Full Disk Access, a Mac with an Intel processor, real Claude Code, and days of use on macOS 26. The black-box suite in `tests/` was not run either; its one scenario about the version (US-14/AC11) follows the change.
