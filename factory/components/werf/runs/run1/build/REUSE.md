# Reuse

## Packages

| Package | Version | Last release | Licence | Reason |
|---|---|---|---|---|
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) (Apple) | 1.8.2, exact | 4 June 2026 | Apache 2.0, fits with publishing under MIT | Commands, options and `--help` of `werfcore-test`. Named in build.yaml. Used by the test program only. |

`WerfCore` and `WerfSystem` use no package. Tag 1.7.2 is of a later date (8 July 2026) but of an older line, so 1.8.2 was taken.

## Per capability

| Capability | Reused | Why, or why built |
|---|---|---|
| Rename without replacing | `renamex_np` with `RENAME_EXCL` | The only call of macOS that never replaces, in one step |
| Copy on one disk | `clonefile` | Costs no space and no time, and is whole or not there |
| Copy to another disk | `read` and `write`, then `fcopyfile` for dates, tags and rights | `copyfile` with callbacks could not stop at an exact byte, which FD3 needs |
| Flush | `F_BARRIERFSYNC` for the journal, `F_FULLFSYNC` for a copy before its original goes | macOS gives the order and the safety |
| Work with other programs | `NSFileCoordinator` | NAT-06; sync programs and editors take part |
| Lock between processes | `flock` | Goes by itself when a process dies |
| JSON | `Codable`, `JSONEncoder` | In Foundation |
| Queue and state | Swift actors, `Mutex` | In the language; checked by the compiler |
| Log | `os.Logger` | Codes only, never a name |
| Tests | Swift Testing, `hdiutil`, `sandbox-exec` | Come with Xcode and macOS |
| Journal and recovery | built | No framework undoes or finishes a file change after a crash. The table of 6.2 is specific to Werf |
| Undo | built | `UndoManager` holds closures. Werf needs a plan that is checked and journaled again |
| File system in memory | built | Needed for the contract suite and for the rehearsal |
| Mutation test | built, one script | No maintained tool for Swift 6.4 was looked for; the script is about 100 lines |
