#!/bin/zsh
# Add --windows to exercise two temporary windows in a logged-in session with Accessibility.
set -euo pipefail
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
xcrun swiftc -target arm64-apple-macos26.0 -swift-version 5 -parse-as-library \
  Sources/Language.swift Sources/QuickAccess.swift Tests/QuickAccessTests.swift -o "$tmp/QuickAccessTests"
"$tmp/QuickAccessTests" "$@"
