## Failure groups (129 failed scenarios, 5 distinct causes)

Grouped by the normalised message of the first failed step (pipeline/failure_groups.py). Scenarios in one group most likely share one cause: look for that cause first, in the build or the stack, before fixing scenarios one by one.

1. **109 scenarios**: `(no message)`
   - failed step: Given a copy is running (3); Given the approval screen is open (2); Given the ghost files of a plan of a plugin are in view (2)
   - in 15 features, for example: Items are copied out of a zip, and a clash waits for a choice; 5,001 items are too many
2. **17 scenarios**: `ASSERT FAILED: no folder plugins/ in /Users/admin/run/build/work (set PLUGIN_REPO)`
   - failed step: Given the install steps of Rename by Pattern, PDF Merge and Split and Note Facts have put them in the plugins folder (1); Given Rename by Pattern was on, and its own install step puts a new version in the plugins folder, with no new build of Werf (1); Given the three plugins are put in the plugins folder by their install steps, and are waiting (1)
   - in 3 features, for example: US-46 AC13 (main); US-46 AC16 (corner)
3. **1 scenarios**: `ASSERT FAILED: /private/tmp/werfsuite-aeqocdin/s-79daua7z/root/home`
   - failed step: And the HOME of the plugin is the user's home (1)
   - in 1 features, for example: An open plugin gets the user's home as HOME
4. **1 scenarios**: `stderr:`
   - failed step: Then the plan is refused by the rules, and nothing has changed or started (1)
   - in 1 features, for example: A plan that makes 31 folders is refused
5. **1 scenarios**: `ASSERT FAILED: no result of the run`
   - failed step: When the plan of the plugin runs without a choice (1)
   - in 1 features, for example: A pattern without a number gives a clash that waits
