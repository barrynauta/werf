# Component: werf

The file manager: a Swift core (`WerfCore`, `WerfSystem`), the macOS app on top of it, and the small test program `werfcore-test` that is never part of the app. Steps 1 to 4 were approved in the parent folder; this component is their handover to the factory.

- Input: `specs/`, copied from the parent folder at the commit named in `sources.yaml`, with the sha256 of every file in `specs/SOURCES.json`. Never edit the copies: a change goes back to the step in the parent folder, gets approved there, and is copied again.
- Run 1 builds the core and the test program. The app follows as an extension of a core that is good enough.
- Progress: `RUN-JOURNAL.md`. Build profile: `build.yaml`. The note for the operator: `../../../05-code/HANDOVER.md`.
