#!/bin/bash
# The tool: copy, move, replace, undo, one stop with recover, and one refused command, in a fresh root.
# The app: WerfTest.app on a fresh test folder shows two panes, copies with F5, undoes it and quits.
set -euo pipefail
cd "$(dirname "$0")"
tool="$PWD/build/werfcore-test"
[ -x "$tool" ] || { echo "First run ./stack.sh up" >&2; exit 1; }
root=$(mktemp -d "${TMPDIR:-/tmp}/werf-smoke.XXXXXX")
trap 'rm -rf "$root"' EXIT
mkdir "$root/a" "$root/b"
input="$root/input"
mkdir "$input"

werf() { "$tool" --root "$root" --json "$@"; }
fail() { echo "FAIL: $1" >&2; exit 1; }
is() { [ "$(cat "$root/$1")" = "$2" ] || fail "$1 does not hold: $2"; }
gone() { [ ! -e "$root/$1" ] || fail "$1 is still there"; }
plan() { printf '%s' "$1" > "$input/request"; werf plan "$input/request" > "$input/plan"; }
ok() { echo "ok: $1"; }

echo one > "$root/a/one.txt"
echo two > "$root/a/two.txt"
echo three > "$root/a/three.txt"

plan '{"origin":"user","action":"copy","items":["a/one.txt"],"to":"b"}'
werf run "$input/plan" > /dev/null
is a/one.txt one; is b/one.txt one
ok "copy"

plan '{"origin":"user","action":"move","items":["a/two.txt"],"to":"b"}'
werf run "$input/plan" > /dev/null
gone a/two.txt; is b/two.txt two
ok "move"

echo "one, changed" > "$root/a/one.txt"
plan '{"origin":"user","action":"copy","items":["a/one.txt"],"to":"b"}'
code=0; werf run "$input/plan" > "$input/out" 2> /dev/null || code=$?
[ "$code" = 1 ] && grep -q '"nameClash"' "$input/out" || fail "a clash without a choice must end with 1, not $code"
is b/one.txt one
ok "refused without a choice, exit code 1"

echo '{"all":"replace"}' > "$input/choices"
werf run "$input/plan" --choices "$input/choices" > /dev/null
is b/one.txt "one, changed"; is .werf-test-trash/one.txt one
ok "replace, with the old file in the test Trash"

plan '{"origin":"user","action":"move","items":["a/three.txt"],"to":"b"}'
printf '{"do":"run","plan":%s}\n{"do":"undo"}\n{"do":"quit"}\n' "$(cat "$input/plan")" | werf session > "$input/out"
[ "$(grep -c '"type":"result"' "$input/out")" = 2 ] || fail "undo gave no result"
is a/three.txt three; gone b/three.txt
ok "undo"

plan '{"origin":"user","action":"move","items":["a/three.txt"],"to":"b"}'
code=0; { werf run "$input/plan" --stop-after 3 > /dev/null; } 2> /dev/null || code=$?
[ "$code" = 137 ] || fail "the stop must end with 137, not $code"
werf recover > "$input/out"
grep -q '"type":"result"' "$input/out" || fail "recover gave no result"
[ "$(cat "$root"/{a,b}/three.txt 2> /dev/null)" = three ] || fail "three.txt must be there once"
[ -z "$(ls -A "$root/state/journal")" ] || fail "a journal is left"
[ -z "$(find "$root" -name '.werf-*.partial' -o -name '.werf-*.old')" ] || fail "a temporary file is left"
ok "stop and recover"

code=0; werf bogus > /dev/null 2>&1 || code=$?
[ "$code" = 2 ] || fail "an unknown command must end with 2, not $code"
ok "unknown command, exit code 2"

./check-release.sh

# The app part presses real keys, so it needs a screen and the Accessibility permission of this terminal.
# A Mac without Swift, such as the virtual one, uses the driver that came along.
developer=$(xcode-select -p 2> /dev/null || true)
{ [ ! -x "$developer/usr/bin/swift" ] && [ ! -x "$developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift" ] &&
    [ -x .build/out/Products/Release/werf-drive ]; } ||
    swift build -c release --product werf-drive > "$input/build" 2>&1 || { cat "$input/build" >&2; fail "werf-drive does not build"; }
python3 -B Tests/app/smoke.py || fail "WerfTest.app"
echo "The smoke test passed."
