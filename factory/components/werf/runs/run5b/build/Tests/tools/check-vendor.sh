#!/bin/bash
# Compares Vendor/SwiftTermView with the SwiftTerm that the package fetched, and prints what differs.
# Ends with 1 when a file differs that is not named here. See Vendor/SwiftTermView/Package.swift.
set -euo pipefail
cd "$(dirname "$0")/../.."
original=.build/checkouts/SwiftTerm
[ -d "$original" ] || swift package resolve
differences=$(diff -rq "$original/Sources/SwiftTerm" Vendor/SwiftTermView/Sources/SwiftTermView || true)
differences+=$'\n'$(diff -q "$original/LICENSE" Vendor/SwiftTermView/LICENSE || true)
# Left out: the shader, and a text about the folder. Added: the folder `Werf`.
others=$(grep -vE '^$|: Shaders\.metal$|/Mac: README\.md$|^Only in Vendor/SwiftTermView/Sources/SwiftTermView: Werf$' <<< "$differences" || true)
if [ -n "$others" ]; then
    echo "FAIL: Vendor/SwiftTermView is not SwiftTerm $(git -C "$original" describe --tags 2>/dev/null):" >&2
    echo "$others" >&2
    exit 1
fi
echo "ok: Vendor/SwiftTermView is SwiftTerm $(git -C "$original" describe --tags) without its shader"
