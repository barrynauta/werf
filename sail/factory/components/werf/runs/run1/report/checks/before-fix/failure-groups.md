## Failure groups (2 failed scenarios, 2 distinct causes)

Grouped by the normalised message of the first failed step (pipeline/failure_groups.py). Scenarios in one group most likely share one cause: look for that cause first, in the build or the stack, before fixing scenarios one by one.

1. **1 scenarios**: `ASSERT FAILED: files changed: ['left', 'left/a.txt']`
   - failed step: And no file has changed (1)
   - in 1 features, for example: Recovery with nothing to do changes nothing
2. **1 scenarios**: `ASSERT FAILED: pause was not taken: [{"id": "<uuid>", "origin": "user", "showGhosts": false, "steps": [{"choice": null, "clash": null, "fingerprint": {"file": "<n>", "modified": <hex>, "size": <n>, "volume": "<uuid>"`
   - failed step: Then it shows the progress of the run and a button to pause it (1)
   - in 1 features, for example: US-8 AC2 (main)
