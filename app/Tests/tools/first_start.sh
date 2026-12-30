#!/bin/zsh
# Starts build/Werf.app where it never ran, and fails when macOS asks the user anything.
# Run it from the package folder in a virtual Mac that nobody uses, never on your own Mac: it starts the real app.
#   Tests/tools/first_start.sh --in-a-virtual-mac
# It looks at the process that shows the questions of macOS, not only at the window of Werf.
set -u
[[ "${1:-}" == --in-a-virtual-mac ]] || { echo "Only for a virtual Mac. See the head of this file."; exit 2 }
[[ "$(sysctl -n kern.hv_vmm_present)" == 1 ]] || { echo "This is not a virtual Mac."; exit 2 }
[[ -e "$HOME/Library/Application Support/Werf" ]] && { echo "Werf ran here before, so this shows nothing."; exit 2 }
drive=.build/out/Products/Release/werf-drive
pkill -x UserNotificationCenter; sleep 1
open -n build/Werf.app || exit 1
sleep 12
result=0
werf=$(pgrep -x Werf) || { echo "Werf did not start."; exit 1 }
echo 'tree "" 1' | $drive $werf | grep -q '^Window' && echo "The window is open." || { echo "No window."; result=1 }
if asks=$(pgrep -x UserNotificationCenter); then
    echo "macOS asks:"; echo 'tree "" 6' | $drive $asks | grep -E 'StaticText|Button'; result=1
else
    echo "macOS asks nothing."
fi
pkill -x Werf
exit $result
