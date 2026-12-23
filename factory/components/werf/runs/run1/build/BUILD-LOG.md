# Build log

## What was done

1. The core with the storage in memory, and its tests.
2. The real storage and `werfcore-test`.
3. The contract suite on memory, APFS and exFAT, and tests through the program.
4. Measurements, the mutation sample, the scan and the documents.

## Faults that our own tests found, all fixed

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

## Where I guessed

The list in DEVIATIONS.md. The ones that matter most for run 2 are 3, 4, 6 and 15.

## What is not proven, or weak

- The mutation score is 81 % on a sample. It is just above the target.
- KILL of the real program covers a move with a replace. For copy, merge and undo the stop is made inside the test process.
- No power cut was tried. The flushes are there, and their order is tested in memory.
- No network disk, no cloud folder and no real sleep was tried.
- The lines of `werfcore-test` are not in the coverage number (0 % there), because it runs as a process of its own. `ToolTests` runs every command, but the text output was only looked at by hand.
- While other programs hold a file, Werf waits up to 30 seconds. That time was not tested.
- `hdiutil` sometimes fails when many images are mounted at once. The tests now mount one at a time and try three times.
- The tests need `sandbox-exec`, which Apple calls deprecated.
