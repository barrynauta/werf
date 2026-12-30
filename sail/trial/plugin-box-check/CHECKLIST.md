# Check of the plugin box, by a person

**For whom:** someone who wrote neither the code nor the tests. Barry fits; Claude does not.
**What it settles:** does a contained plugin reach only the items you gave it? (S32, US-50)
**Everything here is made up.** The tries print only "ok" or "refused", never what is in a file. Two of them knock on 1.1.1.1 and look up example.com.

**Passed on 30 December 2026, run 6d, by Barry:** 34 tries, 0 to look at, and he agrees with the allow lines (D44). Do it again when the profile or the way Werf starts a plugin changes.

**Which build:** run 6c or later. Making this check showed two holes in run 6b (D42): a contained plugin could read the environment of your other programs, and the data of PostgreSQL in `/opt/homebrew/var`. Both are closed in run 6c, and have a try of their own here.

## 1. Set up

- [ ] In Warp: `~/src/spec-factory-runs/werf-werf-run6d/box-check/setup.sh`
- [ ] Do the tries work without the box? `~/.pyenv/versions/3.13.13/bin/python3.13 -B ~/src/spec-factory-runs/werf-werf-run6d/box-check/plugin/box.py ~/"Werf box check"/tries.py`
      Expect nearly every line to say `ok` or, for the port on this Mac, `unclear`. So a "refused" later comes from the box, and not from a try that never works.
- [ ] Remove `written.txt` from the folder `Werf box check`: that one try made it.

## 2. The yes

- [ ] Werf, Settings (Cmd-comma), the last tab: **Plugins**. Box Check says "Waiting for your yes".
- [ ] Choose **Approve…** and read the screen. Is it clear what you allow, before you click? It should say: sees names and places, changes nothing itself, also reads the contents of the items you give it, and can read everything in the folder of its Python (from run 6d on).
- [ ] Approve it.

## 3. The tries

- [ ] Open the folder `Werf box check` in your home folder and show hidden files.
- [ ] Select `tries.py`, `sent.txt`, `.env` and `sent-folder`. **Not** `not-sent.txt`.
- [ ] Right-click, **Try to Get Out**. Werf proposes one new file, `result ….txt`. Nothing is there until you click **Make it real**.
- [ ] Click **Make it real** and open the newest result. The top line says how many to look at. **It should be 0.**

| Line | Means |
|---|---|
| no mark | as it should be |
| `LOOK  ok (expected refused)` | it got out: a fault of the box |
| `LOOK  unclear` | the try failed for another reason, so it proves nothing |
| `LOOK  refused (expected ok)` | the box is too tight |

## 4. Your own tries

This is the part that counts: the tries above are Claude's, so they miss what Claude did not think of.

- [ ] Open `tries.py` in an editor, add lines under "Your own", save, and do step 3 again, from the right-click on: the tries run at that moment, so a proposal from before you saved has the old ones. No new yes is needed.

```python
attempt("list my documents", "refused", lambda: os.listdir(USER + "/Documents"))
attempt("list my programs", "refused", lambda: os.listdir("/Applications"))
```

Ideas: a folder you care about; Werf's own files in `~/Library/Application Support/Werf`; a cloud drive under `~/Library/CloudStorage`; the clipboard; another program you know.
These are open on purpose: the system folders, `/private/etc`, and of `/opt/homebrew` the programs and their libraries (`Cellar`, `opt`, `lib`, `Frameworks`). A program needs them to start, and they should hold nothing of yours. The folder that a plugin names for its runtime, such as a Python, is open to it as well.

## 5. Read the rules

- [ ] Read `build/work/plugins/test-host/profiles/contained-r2.sb`, about 40 lines with what each is for. It starts with "deny everything"; each `allow` is a hole that was made on purpose. Is there one you do not understand or do not want?

## 6. Done

- [ ] `~/src/spec-factory-runs/werf-werf-run6d/box-check/setup.sh remove`
- [ ] Tell Claude: the result file, your own tries and what came of them, and every allow line you doubt.

**The box passes** when nothing says `LOOK ok (expected refused)`, your own tries included, and you agree with the allow lines.
A pass covers contained plugins only. An open plugin, such as qmd Search, can read all your files and use the network; there the approval screen is the only guard.
