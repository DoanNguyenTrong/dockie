#!/bin/zsh
# Add --render to save the transparent Command-Tab decorations in build/app-switcher.
set -euo pipefail
cd "${0:A:h:h}"
export BEN_HOUR=12
exec Tests/run.sh Tests/QuickAccessTests.swift "$@"
