#!/bin/bash
# install.sh <id> <plugins folder>: puts one plugin into the plugins folder of Werf, which the tab Plugins of
# its settings names. Werf asks for the user's yes; this step gives none.
set -euo pipefail
id=$1
if [ $# -ne 2 ] || [ -z "$2" ]; then
    echo "usage: plugins/$id/install.sh <plugins folder>. The tab Plugins of Werf's settings says where it is." >&2
    exit 2
fi
mkdir -p "$2"
to=$(cd "$2" && pwd -P)
cd "$(dirname "$0")/../$id"
# Built when it was not, or when something of it is newer than what was built. A Mac without Swift uses what came along.
if [ ! -f "build/$id/plugin.json" ]; then
    ./build.sh >&2
elif [ -n "$(find Sources Package.swift ../protocol/Sources -newer "build/$id/plugin.json" -print -quit)" ] && xcrun --find swift > /dev/null 2>&1; then
    ./build.sh >&2
fi
# Put together beside the plugins folder's own entries, so Werf never sees half of it.
new=$(mktemp -d "$to/.new-XXXXXX")
trap 'rm -rf "${new:?}"' EXIT
mkdir "$new/bin"
cp "build/$id/bin/$id" "$new/bin/$id"
# Written again here, for a manifest can name a folder of this user.
"$new/bin/$id" --manifest > "$new/plugin.json"
chmod 755 "$new"
rm -rf "${to:?}/${id:?}"
mv "$new" "$to/$id"
trap - EXIT
echo "Installed $to/$id. Open the tab Plugins of Werf's settings to approve it."
