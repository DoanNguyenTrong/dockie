#!/bin/zsh
# Use already-installed speech assets and synthetic audio only.
set -euo pipefail
cd "${0:A:h:h}"
mkdir -p build/tests
tmp=$(mktemp -d "$PWD/build/tests/AppleSpeech.XXXXXX")
trap 'rm -r "$tmp"' EXIT
xcrun swiftc -target arm64-apple-macos26.0 -swift-version 5 -parse-as-library \
  Sources/AppleSpeech.swift Tests/AppleSpeechTests.swift -o "$tmp/AppleSpeechTests"
say -v Samantha -o "$tmp/sample.aiff" "The weather is beautiful today. We are going to the park."
say -v Samantha -o "$tmp/silence.aiff" "[[slnc 3000]]"
afconvert -f m4af -d aac@48000 -c 2 "$tmp/sample.aiff" "$tmp/sample.m4a"
afconvert -f m4af -d aac@48000 -c 1 "$tmp/silence.aiff" "$tmp/silence.m4a"
"$tmp/AppleSpeechTests" "$tmp"
