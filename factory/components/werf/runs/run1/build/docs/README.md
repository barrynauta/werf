# Werf, run 1: the core

Werf is a file manager for the Mac with two panes. This run builds the part that changes files, without a window: the planner, the queue, the journal, recovery, undo, the Trash and the list of recent moves. The program `werfcore-test` drives it inside one folder.

## Start

You need macOS 27 and Xcode 27.3 (Swift 6.4).

```sh
./stack.sh up      # builds, and places build/werfcore-test
./smoke.sh         # a short check in a folder of its own
```

`./stack.sh down` has nothing to stop. `./stack.sh images` prints nothing, for no container is used. The first build fetches one package from GitHub.

## Use

```sh
mkdir -p /tmp/try/left /tmp/try/right && echo hello > /tmp/try/left/a.txt
echo '{"origin":"user","action":"move","items":["left/a.txt"],"to":"right"}' > /tmp/try/request.json
build/werfcore-test --root /tmp/try --json plan /tmp/try/request.json > /tmp/try/plan.json
build/werfcore-test --root /tmp/try run /tmp/try/plan.json
```

## Test

```sh
swift test --enable-code-coverage   # about a minute; mounts small disk images in a temporary folder
swift test --filter WerfCoreTests   # two seconds, all in memory
python3 Tests/tools/mutate.py 100 4 # small faults in the core: do the tests notice?
```

## More

| File | About |
|---|---|
| [ARCHITECTURE.md](ARCHITECTURE.md) | the parts, and the way of a file change |
| [CLI.md](CLI.md) | every command, line and exit code |
| [FILES.md](FILES.md) | the files that Werf writes |
| [TESTING.md](TESTING.md) | the test seams and what each suite proves |
| [../TRACEABILITY.md](../TRACEABILITY.md) | criteria and decisions, with code and tests |
| [../QUALITY.md](../QUALITY.md) | the quality targets, measured |
| [../DEVIATIONS.md](../DEVIATIONS.md) | where the build differs from the specs or fills a gap |
