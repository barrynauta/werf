# Proposal: start from the user's day (a change to SAIL, tried on Werf)

Status: tried on Werf on 23 Dec 2026, measure met. The change to SAIL follows as its own pull request.

## Why

In SAIL the user's side of an app is worked out in step 4 (UX and UI), after the requirements, the architecture and the stories. By then the screens mostly follow decisions already made.

Quadrant run 2b was judged good enough. Within an hour of use on 23 Dec 2026, Barry found that:

- a quick item on the day planner could not be armed: the rule itself was wrong;
- a drag on the timeline seemed to do nothing;
- the description had no visible way to save.

The first is the expensive kind. The build followed the specification, so no test could find it.

## What changes

For the Personal App template (`pna`) only:

| # | Change | Where in SAIL |
|---|---|---|
| 1 | **Day situations.** The user dictates three to five real moments: what they are doing, what they want, what gets in the way. AI writes them down and does not make them up. Each user flow names the situation it serves. | step 1, before the requirements |
| 2 | **Walkthrough.** The user does those situations in a rough clickable mock-up, without help, thinking aloud. Every hesitation is noted, and becomes a changed requirement, a question or "leave it". | end of step 1, before the architecture |
| 3 | **The cost of a no.** A proposed answer that rules something out says what the user then cannot do. For Quadrant: "you can't start a focus timer on a quick item". | the question tables of every step |

Situations may cross tools (for Werf: Warp, Claude, Finder), because the user's day does.

Middleware keeps its process. A light form could come later: one walkthrough for the developer who integrates it and one for the operator who runs it. It is not part of this proposal.

## The trial on Werf

Werf fits: its requirements are approved, the architecture has not started, and a clickable mock-up exists (`04-ux-ui/mockups/main-window.html`). The requirements came first here, so the trial tests the walkthrough and the situations as a check on them, not as their starting point.

1. Barry dictates three to five situations (about 10 minutes).
2. Claude checks which ones the mock-up can play, and adds only what is missing for those.
3. Barry walks through them (about 15 minutes); Claude notes the hesitations.
4. Claude lists each finding with the requirement it touches. Barry decides; the answers are carried into step 1.
5. Claude goes back over the answered questions that ruled something out, and adds what each one costs. Barry looks only at those.

## How we judge it

Proposed measure, fixed before the trial starts:

- **Keep it** when it changes at least three requirements that validation rounds 1 and 2 did not raise, for at most one hour of Barry's time.
- **Drop or change it** when it finds less, or when the findings are only about looks, which step 4 would catch anyway.

One limit: Barry has already seen this mock-up and liked it, so he may hesitate less than with a new one. A second app would give a fairer test.

## Result (23 Dec 2026)

**The measure is met.** Barry's part, the walkthrough and the pass over earlier answers, took about half an hour.

| Part | What it changed | Raised by validation rounds 1 and 2? |
|---|---|---|
| Walkthrough (D10) | A file can be dropped on a folder in the sidebar or on a place; a drag moves on the same disk and copies to another. The sort order is kept per folder. A folder is added to the places by dragging. The one bar says that it finds files. A search without a result shows what was searched and the nearest matches. The places are visible from the start. | no; round 1 did raise that sorting was not described, but not that it should be kept |
| The cost of a no (D11) | The parts that both situations need moved from build phase 3 to phase 1. A list of recent moves survives a restart. A Claude session outside Werf can be allowed for a folder for good. Own favorites can always be added. | no |
| Questions that came up on the way | Dragging files to and from any other application (WRF-R91, D11). Resizing the panes by dragging the divider. | no |

What we learned:

- **The most basic actions were missing.** Dropping a file on a folder in the sidebar, dragging a file into another application and resizing a pane are so normal that nobody wrote them down, and no reviewer missed them.
- **The build order was wrong for the user.** The main use of the app came third. Only a real situation showed that.
- **Do the cost of a no while the questions are asked**, before the step is approved. Here it came after, and the step had to be approved again.
- **Questions keep coming after the walkthrough.** The resizing came up minutes after step 1 was approved. A short second look, after the findings are worked into the mock-up, belongs in the step.

Limits: one app and one user, two situations instead of three to five, and a user who already knew the mock-up. Some findings came from Claude checking the requirements against a situation, not from a hesitation. The next personal app is the second test.

## If it is kept

One pull request on SAIL: the step 1 writer brief and requirements template for `pna`, the walkthrough with its second look, the question table template, and a check that every flow names a situation. This page stays in the Werf repository as the record of the trial.
