#!/bin/bash
exec "$(dirname "$0")/../protocol/install.sh" pdf-merge-split "$@"
