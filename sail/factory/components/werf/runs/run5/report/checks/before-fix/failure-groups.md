## Failure groups (7 failed scenarios, 6 distinct causes)

Grouped by the normalised message of the first failed step (pipeline/failure_groups.py). Scenarios in one group most likely share one cause: look for that cause first, in the build or the stack, before fixing scenarios one by one.

1. **2 scenarios**: `stderr:`
   - failed step: Then the plan has no step of kind "trash" (1); And the entry "out" itself is named with a reason (1)
   - in 1 features, for example: Without extras in the request an extra item stays; A zip made to attack writes nothing outside the new folder
2. **1 scenarios**: `ASSERT FAILED: ('tool.sh', <n>, <n>)`
   - failed step: And ditto unpacks "left/Project.zip" to the same contents, names, dates and run right (1)
   - in 1 features, for example: A zip made by Werf unpacks with ditto to the same contents, names, dates and run right
3. **1 scenarios**: `(no message)`
   - failed step: And "right/a 2.txt" holds "content of a.txt" (1)
   - in 1 features, for example: Items are copied out of a zip, and a clash waits for a choice
4. **1 scenarios**: `ASSERT FAILED: Werf says 'Git could not read this repository.': not so after <n> s (last: []); on screen: ['Werf', 'Places', 'Sidebar', 'Left pane, r', 'active', 'More parts of the path', 'Macintosh HD', 'werfsuite-blx5q3e_', 's-vxqrkayx', 'root', 'home', 'Name, sorted, smallest or oldest first', 'Si`
   - failed step: Then the line at the bottom says that git did not answer as it should, and the list still works (1)
   - in 1 features, for example: A git that prints lines of nonsense leaves the list working -- @1.2 
5. **1 scenarios**: `ASSERT FAILED: the first items were in view after <n> ms (the rest of the step passes)`
   - failed step: Then the first items are in view within 1 second, and Werf keeps working while the rest is read (1)
   - in 1 features, for example: US-37 AC15 (corner)
6. **1 scenarios**: `ASSERT FAILED: [<n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>, <n>]`
   - failed step: Then 19 of the 20 "zipShown" times are at most 1000 ms (1)
   - in 1 features, for example: A zip with 20,000 items shows its first items
