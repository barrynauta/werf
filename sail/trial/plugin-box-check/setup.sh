#!/bin/bash
# Puts the plugin Box Check into Werf, and its folder with made-up files into the home folder.
# Werf asks for a yes before it runs. "./setup.sh remove" takes both away again.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
plugins="$HOME/Library/Application Support/Werf/plugins"
folder="$HOME/Werf box check"
if [ "${1:-}" = remove ]; then
  rm -rf "$plugins/box-check"
  [ -d "$folder" ] && mv "$folder" "$HOME/.Trash/Werf box check $(date +%Y%m%d-%H%M%S)"
  echo "The plugin is gone, the folder is in the Trash. Werf removes the plugin's own data at its next start."; exit
fi
[ -d "$plugins" ] || { echo "No plugins folder. Start Werf (run 6b or later) once."; exit 1; }
[ -e "$folder" ] || cp -R "$here/folder" "$folder"
"$here/manifest.sh" "$plugins" >/dev/null
echo "Ready. The files are in: $folder"
