# Proposal: start from the user's day (a change to SAIL, tried on Werf)

Status: proposal, 23 Dec 2026. For decision by Barry. Nothing in SAIL changes until the trial is judged.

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

## If it is kept

One pull request on SAIL: the step 1 writer brief and requirements template for `pna`, the question table template, and a check that every flow names a situation. Until then this page stays in the Werf repository, which is private; SAIL is public.
