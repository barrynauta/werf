#!/bin/bash
# Werf.app holds no name of the test build (ARCHITECTURE 5.9, OWT-A02); WerfTest.app holds them all.
set -euo pipefail
cd "$(dirname "$0")"
found=0
for name in test.json do.jsonl seen.jsonl --test-folder realInput signedAs WERF_TEST_FOLDER killAtSave .werf-test-trash noCaseDisks reduceMotion; do
    if grep -rqF -e "$name" build/Werf.app; then echo "FAIL: Werf.app holds $name" >&2; found=1; fi
    grep -rqF -e "$name" build/WerfTest.app || { echo "FAIL: WerfTest.app does not hold $name, so this check proves nothing" >&2; found=1; }
done
[ "$found" = 0 ] && echo "ok: Werf.app holds nothing of the test build"
exit "$found"
