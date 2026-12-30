# Build log

## Run 2

### What was done

1. The core changes of D22, and what the app needs from the core (EXTEND-NOTES.md).
2. Reading folders, file events, Spotlight, cloud drives, Finder's lists and the data files.
3. The app and its test build, from one set of sources.
4. Three ways to test the app: its model in the test process, the app with the driver inside (the stage), and the app with a real keyboard and pointer.
5. Measurements, the mutation sample, the scan and the documents.

### Faults that our own tests found, all fixed

1. Undo from the Trash was refused when the test folder was reached through a link.
2. File events were lost while the watched folders changed.
3. A busy large folder was read again many times at once.
4. A change in the old folder could cancel the opening of another one.
5. A drag with Cmd of a selected item took it out of the selection first.
6. The progress in the status line was hidden for VoiceOver.
7. Back and Forward did not have the identifiers of 5.9.
8. "For all" also changed clashes that already had a choice.
9. The list of recent moves did not follow the clock.
10. A rename that ended late took the selection from the user.
11. The settings of keys further down, and the menu of the empty space, could not be reached through accessibility.
12. A failed download for a drag to another application was tried twice.
13. The one bar hung over the first row of the list, and let clicks at its edge fall through to it. Only the run on the real screen showed this.

After the first run of the black-box suite of run 2:

14. A protected folder whose path was typed in the one bar was called "no such folder" (US-3/AC16). Werf now says that macOS protects it, with the button.
15. In the test build a link to a protected folder still opened it. Only the test build had this fault.

Compile errors and faults in the tests are not counted.

### What is not proven, or weak

- **The scenarios on the real screen.** The first full run passed 60 of 64. One failure was fault 13. For the other three the scenario was wrong, not Werf: two asked for an empty text, one started a drag while macOS still showed the end of the last one. After the repair, and with four new scenarios, all 68 passed in one run on the final signed build.
- **The signing key.** macOS asked at times whether codesign may use the key "Barry Local Code Signing": from 18:36 to about 19:35 and from 19:58 to about 20:17. Only a person may answer that, so the build waited. Without "Always Allow" it can ask again at the next build. It asked again on 23 December at about 23:18, and two hours later nobody had answered. The build with the fixes 14 and 15 was placed on 24 December at 08:40.
- **One test failed once.** "A recovery with nothing to do" of ToolTests got no exit code 0 from a plain move, while many disk images and a scan ran beside it. It passed in every run after that, and 1,200 of the same moves worked. The cause is not known. The test prints the answer of the program now.
- The views have no coverage number, because the scenarios run the app as a process of its own.
- Sharing, notifications, Finder's lists, Spotlight and cloud drives are answered by `test.json` in the tests. With the real ones Werf was only started, on an empty home folder.
- Werf waits up to 30 seconds for another program that holds a file. That time was not tested.
- Menus were tested by one app at a time. When several copies run at once, macOS closes the menu of one when another opens.

### Where I guessed

The list "Run 2: choices where the specs were silent" in DEVIATIONS.md.

## Run 1

### What was done

1. The core with the storage in memory, and its tests.
2. The real storage and `werfcore-test`.
3. The contract suite on memory, APFS and exFAT, and tests through the program.
4. Measurements, the mutation sample, the scan and the documents.

### Faults that our own tests found, all fixed

1. Undo of a merge by move did nothing, because the removed folder was not there at the check.
2. A new or doubled item whose name was taken late got "a copy copy".
3. A failure while an old item was put back could hide a test stop.
4. "Replace all" on folders without a Trash was refused inside a merge.
5. On exFAT the hidden `._` files were listed, and so could be copied as items.
6. The state folder was readable by others.
7. A lock that could not be taken closed its file twice.
8. The download mark lost its time and source at a copy.
9. Undo of a move with replace between two disks stopped halfway: the moved file was in both places, and the old file stayed in the Trash. Nothing was lost. The test that found this was written because of the mutation sample.

After the first run of the black-box suite:

10. A pause during a hold stopped the run but gave no `paused` line (US-8/AC2). A pause with a resume right behind it could miss that line too. Every pause is told now.

Compile errors and faults in tests are not counted.

### Where I guessed

The list in DEVIATIONS.md. The ones that matter most for run 2 are 3, 4, 6 and 15.

### What is not proven, or weak

- The mutation score is 81 % on a sample. It is just above the target.
- KILL of the real program covers a move with a replace. For copy, merge and undo the stop is made inside the test process.
- No power cut was tried. The flushes are there, and their order is tested in memory.
- No network disk, no cloud folder and no real sleep was tried.
- The lines of `werfcore-test` are not in the coverage number (0 % there), because it runs as a process of its own. `ToolTests` runs every command, but the text output was only looked at by hand.
- While other programs hold a file, Werf waits up to 30 seconds. That time was not tested.
- `hdiutil` sometimes fails when many images are mounted at once. The tests now mount one at a time and try three times.
- The tests need `sandbox-exec`, which Apple calls deprecated.
