## Failure groups (1 failed scenarios, 1 distinct causes)

Grouped by the normalised message of the first failed step (pipeline/failure_groups.py). Scenarios in one group most likely share one cause: look for that cause first, in the build or the stack, before fixing scenarios one by one.

1. **1 scenarios**: `ASSERT FAILED: Werf says 'macOS protects it': not so after <n> s (last: []); on screen: ['Werf', 'Places', 'Sidebar', 'Left pane, before', 'active', 'More parts of the path', 'Macintosh HD', 's-8vhaj2ay', 'root', 'home', 'Name, sorted, smallest or oldest first', 'Size', 'Changed', 'Kind', 'before', `
   - failed step: Then Werf says why it cannot show the folder, with a button that opens the system setting (1)
   - in 1 features, for example: A protected folder opened by its path in the one bar
