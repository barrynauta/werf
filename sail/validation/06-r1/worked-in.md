# Validation 06-r1: worked in

29 Dec 2026. The findings of [findings.md](findings.md) were worked in by the session that wrote the drafts, not checked by a separate verifier. The owner decided F1, F8 and F10 the same day (S33, S34, S35, D33) and approved the fixes of F1 to F3.

**Count: 3 blockers, 8 majors, 5 minors.** The stories went from 110 to 122 criteria (84 main, 38 corner).

| Finding | Verdict | What was done |
|---|---|---|
| F1 | confirmed, for the owner | S33, accepted: open plugins run under a profile too (`open-r1.sb`) and write only their own folder, the fresh folder and the folders of `writes` in the manifest, shown on D18. WRF-R101, WRF-R104, 5.10, 6.14, 9.1; new approval text; US-46 AC4 and AC19, US-50 AC17, US-53 AC1 |
| F2 | confirmed, blocker | a sent folder gets no read rule: it is a name and a place only, and its files are read only when sent themselves. WRF-R112, 6.14; US-50 AC13 |
| F3 | confirmed, blocker | `process-fork` denied in the contained profile (a plain Python or Swift plugin does not need it; to be confirmed by the new trial); every plugin starts in its own process group, and TERM and KILL go to the group at idle, off, fault and quit. WRF-R104, WRF-R113, 6.14; US-50 AC14, US-47 AC19 (an open plugin that forks) |
| F4 | confirmed | `process-exec` only for the exact files PROGRAM and RUNTIME_PROGRAM. 6.14, `contained-r1.sb`; US-50 AC15 |
| F5 | confirmed | the runtime program and its version (`--version`) are in the fingerprint; A20 changed. WRF-R103, 5.10, 9.1; US-46 AC18 |
| F6 | confirmed | disk limits: 1 GB for the data folder (a setting, `pluginDataMB`) and 500 MB for one fresh folder, checked every 5 seconds, after each answer and before a start; fault `pluginDisk`. WRF-R113, 5.10, 6.14, 9.1; US-47 AC18; texts `set.pluginData`, `plug.fault.disk` |
| F7 | confirmed | every time limit is a fault, also for a column and a source. WRF-R109, 6.14; US-49 AC5, US-53 AC5 |
| F8 | confirmed, for the owner | S34, accepted with an addition: D18 says that a plugin cannot read folders that macOS protects unless the user gives it access, and a `cannot` with `access` makes Werf name the program and open System Settings at the right place; Werf switches nothing. New WRF-R117; 5.10, 6.14; US-46 AC17, US-50 AC18; texts `plug.ok.protected`, `plug.access*` |
| F9 | confirmed | no global metadata: only for the plugin's own paths and the folders above them. `contained-r1.sb` and 6.14. **Not tried yet**: a step before the build is in `trial/plugin-sandbox/RESULTS.md`; US-50 AC16 |
| F10 | confirmed, for the owner | S35, accepted: the file stays; Werf keeps its own record of each yes as in 6.5, and a yes it did not record means waiting again. WRF-R103, 5.10, 6.14, 9.1; US-46 AC20 |
| F11 | confirmed | no requirement asks for Cancel, and the proposal does not imply one: US-47 AC7 removed (the others renumbered), the Cancel of the notice and the Esc of NAVIGATION 8 taken out, choice 38 of SCREENS removed |
| F12 | confirmed | standard error is read all the time and thrown away, so it never blocks. 5.10 |
| F13 | confirmed | the proposal now names the command `sandbox-exec`, and says that it calls `sandbox_init` inside |
| F14 | confirmed | the note on other languages removed; every plugin runs under its profile, and one that cannot start there is a `pluginCrash`. US-50 notes, 9.2 |
| F15 | confirmed | the fresh folder is removed as soon as the plan ran or was cancelled, at a fault and at a quit; after a crash at the next start. WRF-R108, 5.10; US-48 AC12 |
| F16 | confirmed | `sandbox-exec` becomes the plugin, so its process is the one Werf started; memory is the sum over its process group. 6.14 |

Also in this round, from the owner (D33): the host knows no plugin, and the four first plugins are built and tested in their own folders with a small test host and put in the plugins folder by their own install step (WRF-R100, WRF-R116, 5.10, 8.1; US-46 AC13 and AC16, US-52 AC12). Because open plugins now need a profile too, no plugin starts on a Mac without a sandbox (WRF-R104, US-50 AC8).
