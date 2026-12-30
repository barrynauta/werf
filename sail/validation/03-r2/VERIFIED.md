# Validation 03-r2: the 8 stories of build phase 2

25 Dec 2026. Two fresh agents, one lens each: [TST.md](TST.md) (testability) and [CON.md](CON.md) (consistency). The findings were checked against the text by the session that wrote the stories, not by a separate verifier.

**Count: 0 blockers, 19 majors, 15 minors, with doubles.** The stories went from 119 to 153 criteria. All are gaps between the approved steps 1 and 2 and the draft; nothing new was added to what Werf does.

| Findings | Verdict | What was done |
|---|---|---|
| TST-1, TST-2 | confirmed | needs step 2: question A15 (test build). The criteria stay as they are |
| CON-1 | confirmed by the trial app | US-18 AC3 names a session without the connection; needs step 2: question A16 |
| TST-3, TST-4, CON-5, CON-6, CON-14 | confirmed | US-16 AC14, AC17, AC20 to AC23, AC25; US-22 AC11 |
| TST-5, CON-12 | confirmed | US-20 AC17, AC19 to AC22, AC25. The limits of 2,000 steps, 5 tabs and 200 items stay without a criterion: values of 5.4, tested by the builder |
| TST-6, CON-3 | confirmed, the most important | US-20 AC23, US-21 AC4 and AC20 |
| TST-7, CON-4, CON-13 | confirmed | US-19 AC13, AC16 to AC20; US-20 AC14 |
| TST-8, CON-15 | confirmed, a choice | US-15 AC16 to AC18 and question S9 |
| TST-9 | partly | US-15 AC19 for the failing item. The naming of items from Claude stays tested with one action, because one piece of code does it for all four |
| TST-10 | confirmed | US-16 AC24, US-17 AC15, US-20 AC24 |
| TST-11 | confirmed | US-21 AC1 and AC4 name the means; AC19 for `mv` |
| TST-12, CON-7 | confirmed | US-15 AC20, US-21 AC22 and AC23, US-22 AC12 and question S10 |
| CON-2 | confirmed | US-20 AC16 |
| TST-13 to TST-19, CON-8 to CON-11 | confirmed | worked in, except the steps of the boat, which step 4 sets |
