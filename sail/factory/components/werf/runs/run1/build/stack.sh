#!/bin/bash
# Builds and places the program of this run. See docs/README.md.
set -euo pipefail
cd "$(dirname "$0")"

case "${1:-}" in
up)
    swift build -c release --product werfcore-test
    mkdir -p build
    # A new file under the old name: a copy that still runs is not disturbed.
    cp "$(swift build -c release --show-bin-path)/werfcore-test" build/werfcore-test.new
    mv -f build/werfcore-test.new build/werfcore-test
    echo "Placed build/werfcore-test."
    echo "The Werf app is not part of run 1, so there is nothing else to start."
    ;;
down)
    echo "Nothing keeps running, so there is nothing to stop."
    ;;
images)
    # No container images are used.
    ;;
*)
    echo "usage: ./stack.sh up | down | images" >&2
    exit 2
    ;;
esac
