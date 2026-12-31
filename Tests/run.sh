#!/bin/zsh
# Compile one @main test against the app, with its own preferences and offline speech models.
set -euo pipefail
if (( $# == 0 )) || [[ ! -f $1 || $1 != *.swift ]]; then
  echo "Usage: Tests/run.sh Tests/LocalizationTests.swift [test arguments...]" >&2
  exit 2
fi
testFile=${1:a}
shift
cd "${0:A:h:h}"
mkdir -p build/tests
tmp=$(mktemp -d "$PWD/build/tests/run.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
app="$tmp/DockieTests.app/Contents"
mkdir -p "$app/MacOS" "$tmp/home"
tools/tinyasr.sh "$app/Resources"
xcrun swiftc -sdk "$(xcrun --sdk macosx --show-sdk-path)" -target arm64-apple-macos26.0 \
  -swift-version 5 -Onone -j8 -parse-as-library -D DOCKIE_TEST -module-name Dockie \
  -import-objc-header build/tinyasr/include/tinyasr.h build/tinyasr/libtinyasr.a \
  Sources/*.swift "$testFile" -o "$app/MacOS/DockieTests"
BEN_HOME="$tmp/home" BEN_DOCK_DOMAIN="app.dockie.tests.$(uuidgen)" BEN_MOUSE=none "$app/MacOS/DockieTests" "$@"
