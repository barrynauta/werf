#!/bin/bash
# build.sh <id>: builds one plugin of this repository into plugins/<id>/build/<id>, as it stands in the plugins folder.
set -euo pipefail
id=$1
cd "$(dirname "$0")/../$id"
swift build -c release --product "$id"
new="build/$id.new"
rm -rf "$new"
mkdir -p "$new/bin"
cp "$(swift build -c release --show-bin-path)/$id" "$new/bin/$id"
"$new/bin/$id" --manifest > "$new/plugin.json"
rm -rf "build/$id"
mv "$new" "build/$id"
echo "Built plugins/$id/build/$id."
