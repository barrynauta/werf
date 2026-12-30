# Validation 03-r4: the 9 stories of build phase 4

27 Dec 2026. One fresh agent with two lenses, testability and consistency: [REVIEW.md](REVIEW.md). The findings were worked in by the session that wrote the stories, not checked by a separate verifier.

**Count: 1 blocker, 24 majors, 5 minors.** The stories went from 134 to 161 criteria. The numbers in REVIEW.md are those of the first draft.

| Findings | Verdict | What was done |
|---|---|---|
| R-1, R-13, R-14, R-15, R-16, R-19, R-20 | confirmed, step 2 | additions to 5.3, 5.7, 5.8 and 5.9 of the architecture, as a draft |
| R-2, R-3, R-4 | confirmed, files could be lost | US-36: the source is read again at Enter, names are matched by the rule of the disk, links are never followed; five criteria added, and 6.8 of the architecture |
| R-5, R-6, R-7 | confirmed | US-37: a move out of a zip is refused, "Unzip" always makes a new folder, and what a zip is not |
| R-8, R-24 | confirmed | an older file has Replace chosen beforehand; a newer one is never replaced without a choice (S19) |
| R-9 | confirmed, for the owner | question S21; WRF-R39 changes after the yes |
| R-10, R-11, R-12, R-22, R-23, R-25 | confirmed | US-37 and US-38 say one exact result |
| R-17 | confirmed | the order of the words is written down; Ignored is left out |
| R-18 | confirmed | 5,000 folders, as in 5.3 |
| R-21 | confirmed | the marks are an area in NAVIGATION 7 |
| R-26, R-27, R-30 | confirmed | criteria added |
| R-28 | confirmed, for the owner | question S22 |
| R-29 | confirmed | moved to the build notes of step 5 |

The tests behind the rules for zip and git are in 9.2 of the architecture.
