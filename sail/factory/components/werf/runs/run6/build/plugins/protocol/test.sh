#!/bin/bash
# test.sh <id>: builds one plugin and runs its tests with the test host. Needs no build of Werf.
set -euo pipefail
cd "$(dirname "$0")/../$1"
./build.sh
swift test
