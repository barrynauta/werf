## Failure groups (27 failed scenarios, 9 distinct causes)

Grouped by the normalised message of the first failed step (pipeline/failure_groups.py). Scenarios in one group most likely share one cause: look for that cause first, in the build or the stack, before fixing scenarios one by one.

1. **19 scenarios**: `(no message)`
   - failed step: Given the preview area is open (3); Given a session's plan put a file in the Trash after it had changed that file (1); Given a session changed a file, and the Mac then sleeps for 8 days (1)
   - in 3 features, for example: US-21 AC21 (main); US-21 AC22 (corner)
2. **1 scenarios**: `ASSERT FAILED: no integer field version in versions/changes.jsonl: {"after":{"file":"<n>","modified":<hex>,"size":<n>,"volume":"<uuid>"},"certainty":"reported","folder":"private/tmp/werfsuite-afm_iuq9/s-ioxy1eb5/root/home/Documents/A","id":"c508f5da-934f`
   - failed step: Then the state file "versions/changes.jsonl" exists and holds a version (1)
   - in 1 features, for example: The state file versions/changes.jsonl holds a version -- @1.2 
3. **1 scenarios**: `ASSERT FAILED: Werf lists both files with the reason (no Trash): not so after <n> s (last: False); ghost files offered: True; on screen: []`
   - failed step: Then both files are unchanged, and Werf lists them with the reason (1)
   - in 1 features, for example: US-21 AC20 (main)
4. **1 scenarios**: `ASSERT FAILED: no reason 'Cloud does not offer this': the grey item says ['Remove Download'], AXHelp None, no other line has it`
   - failed step: Then the action is grey and says why (1)
   - in 1 features, for example: US-27 AC11 (main)
5. **1 scenarios**: `ASSERT FAILED: no reason 'not completely in the cloud yet': the grey item says ['Remove Download'], AXHelp None, no other line has it`
   - failed step: Then "Remove Download" is grey and says that the file is not completely in the cloud yet, and the file is unchanged (1)
   - in 1 features, for example: US-27 AC14 (corner)
6. **1 scenarios**: `ASSERT FAILED: scrolling does not bring the first folders back: one (<n>, <n>), end (434.0, 154.0, 141.0, <n>), at (464.0, 258.0), scroll bars [], scroll areas []`
   - failed step: Then the last two columns can be read, and the others are reached by scrolling (1)
   - in 1 features, for example: US-29 AC20 (corner)
7. **1 scenarios**: `ASSERT FAILED: Arrange is grey and says why: not so after <n> s (last: AssertionError("no reason on the button: ['Arrange', 'None', 'None', 'Werf', 'Places', 'Sidebar', 'Left pane, c', 'active', 'More parts of the path', 'Macintosh HD', 'werfsuite-afm_iuq9', 's-wdtg5fgd', 'root', 'home', 'c', 'Right`
   - failed step: Then it is grey and says why (1)
   - in 1 features, for example: US-30 AC9 (main)
8. **1 scenarios**: `ASSERT FAILED: the reason given for a locked file is another one: ['locked.txt is not done: Macintosh HD cannot keep links, so the link stays where it was.']`
   - failed step: Then it is refused with the reason, and the other files of the selection have the tag (1)
   - in 1 features, for example: US-31 AC11 (corner)
9. **1 scenarios**: `ASSERT FAILED: the window is back: not so after <n> s (last: [])`
   - failed step: Then the copy goes on, and a click in the Dock brings the window back with its progress (1)
   - in 1 features, for example: US-8 AC4 (main)
