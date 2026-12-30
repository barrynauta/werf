#!/bin/bash
# support/vm.sh [behave args]: one UI run in a throwaway VM; at most two at a time (macOS runs two VMs).
RUN="$(cd "$(dirname "$0")/../../.." && pwd)"
L=/tmp/werf-run4-vmslot
while :; do
  for n in 1 2; do
    if mkdir "$L$n" 2>/dev/null; then
      trap 'rmdir "$L$n"' EXIT
      sleep $((n * 2))   # the VM name holds the second of the start
      ~/.pyenv/versions/3.13.13/bin/python3 ~/src/spec-factory-runs/_tools/engine-cc0452a/pipeline/ui_vm.py "$RUN" "$@"
      exit $?
    fi
  done
  sleep 5
done
