# Werf: decisions across steps

Decisions that change more than one step, or that change course after a step was approved. Each row says the decision as it holds now.

| # | Date | From | Decision | Approver | What follows | Steps affected | Carried |
|---|---|---|---|---|---|---|---|
| D1 | 2026-12-23 | chat: validation round 1 of step 1 | Werf runs outside the App Sandbox, with the hardened runtime (ADR-001). Barry: "Ok, bypass the sandbox rule for this one". | Barry | NAT-10 changed for Werf through `rules-own.json`; WRF-R54 stands | 1, 2, 5, 6 | step 1: no text change needed; steps 2, 5 and 6 when written |
| D2 | 2026-12-23 | chat: validation round 1 of step 1 | Emptying the Trash asks for a confirmation first. Barry: "Empty trash - should ask for a confirmation". | Barry | WRF-R28 and FLOW.08 get the confirmation (STD-14) | 1, 3, 4 | step 1: WRF-R28, FLOW.08 (23 Dec 2026) |
| D3 | 2026-12-23 | chat: "make werf be a fully claude driven file manager"; "yes to all" to Claude's proposal | Claude sees and uses Werf; a changes view, a sessions list, search by meaning and recipes are added. The one bar offers "Ask Claude" when nothing matches; a new Claude tab starts in the folder in view (changes Q17); Claude may read contents after one question per folder (changes Q31). Browsing, copying, preview and undo never wait for Claude; Claude never starts by itself; "Delete now" and emptying the Trash stay the user's. Of the Claude parts, WRF-R82, WRF-R83 and WRF-R84 are built first, after the ghost files (WRF-R73). | Barry | WRF-R82 to WRF-R88 and FLOW.17 to FLOW.19 added; WRF-R15, WRF-R48, WRF-R49, WRF-R52, WRF-R53, WRF-R66, WRF-R67, WRF-R71, WRF-R73, WRF-R75, WRF-R78, FLOW.09 and FLOW.15 changed | 1 to 6 | step 1 (23 Dec 2026) |
| D4 | 2026-12-23 | chat: the same proposal | No plugins in version 1. | Barry | WRF-R22, WRF-R23 and FLOW.13 taken out; Q3 and V8 kept for later | 1 to 6 | step 1 (23 Dec 2026) |
| D5 | 2026-12-23 | chat: the same proposal | No batch rename screen in version 1; renaming many items goes through a request in plain words. | Barry | WRF-R40 taken out, WRF-R78 covers it | 1, 3, 4 | step 1 (23 Dec 2026) |
