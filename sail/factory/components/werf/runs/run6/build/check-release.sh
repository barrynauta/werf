#!/bin/bash
# Werf.app holds no name of the test build (ARCHITECTURE 5.9, OWT-A02); WerfTest.app holds them all.
set -euo pipefail
cd "$(dirname "$0")"
found=0
for name in test.json do.jsonl seen.jsonl --test-folder realInput signedAs WERF_TEST_FOLDER pluginTimes killAtSave .werf-test-trash noCaseDisks reduceMotion; do
    if grep -rqF -e "$name" build/Werf.app; then echo "FAIL: Werf.app holds $name" >&2; found=1; fi
    grep -rqF -e "$name" build/WerfTest.app || { echo "FAIL: WerfTest.app does not hold $name, so this check proves nothing" >&2; found=1; }
done
[ "$found" = 0 ] && echo "ok: Werf.app holds nothing of the test build"
# The plugins of this repository are no part of an app (D33). The names come from the plugins themselves.
for app in build/Werf.app build/WerfTest.app; do
    if find "$app" -name plugin.json -not -path '*/.claude-plugin/*' | grep .; then echo "FAIL: $app holds a plugin" >&2; found=1; fi
    for name in own.rename own.pdf own.notes qmd.name qmd.about qmd.title qmd.label qmd.missing rename-pattern pdf-merge-split note-facts qmd-search "Rename by Pattern" "PDF Merge and Split" "Note Facts" "qmd Search" "is protected or damaged" "qmd is not installed" made-up-plugin; do
        if grep -rqF -e "$name" "$app"; then echo "FAIL: $app holds $name" >&2; found=1; fi
    done
done
[ "$found" = 0 ] && echo "ok: no app holds a plugin of this repository"
exit "$found"
