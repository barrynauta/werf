## Failure groups (2 failed scenarios, 2 distinct causes)

Grouped by the normalised message of the first failed step (pipeline/failure_groups.py). Scenarios in one group most likely share one cause: look for that cause first, in the build or the stack, before fixing scenarios one by one.

1. **1 scenarios**: `ASSERT FAILED: the result names three.txt with the reason 'no access to it': not so after <n> s (last: AssertionError('| Second pane | on | Home | Downloads | Documents | Desktop | Applications | Favorites | Devices | Macintosh HD | Claude sessions | No session in the last <n> hours | Recent | target |`
   - failed step: And the third is still on the boat and in its folder, and the result names it with the reason (1)
   - in 1 features, for example: US-15 AC19 (main)
2. **1 scenarios**: `ASSERT FAILED: the area is hidden: not so after <n> s (last: False)`
   - failed step: Then the area is hidden, the button shows that it is off (1)
   - in 1 features, for example: US-16 AC20 (main)
