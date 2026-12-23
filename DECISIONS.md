# Werf: decisions across steps

Decisions that change more than one step, or that change course after a step was approved. Each row says the decision as it holds now.

| # | Date | From | Decision | Approver | What follows | Steps affected | Carried |
|---|---|---|---|---|---|---|---|
| D1 | 2026-12-23 | chat: validation round 1 of step 1 | Werf runs outside the App Sandbox, with the hardened runtime (ADR-001). Barry: "Ok, bypass the sandbox rule for this one". | Barry | NAT-10 changed for Werf through `rules-own.json`; WRF-R54 stands | 1, 2, 5, 6 | step 1: no text change needed; steps 2, 5 and 6 when written |
| D2 | 2026-12-23 | chat: validation round 1 of step 1 | Emptying the Trash asks for a confirmation first. Barry: "Empty trash - should ask for a confirmation". | Barry | WRF-R28 and FLOW.08 get the confirmation (STD-14) | 1, 3, 4 | step 1: to carry with the answers of validation round 1 |
