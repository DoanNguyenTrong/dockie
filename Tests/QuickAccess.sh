#!/bin/zsh
# Add --windows for AX window switching or --render to save the synthetic switcher previews.
set -euo pipefail
cd "${0:A:h:h}"
export BEN_HOUR=12
exec Tests/run.sh Tests/QuickAccessTests.swift "$@"
