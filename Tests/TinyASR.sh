#!/bin/zsh
# Exercise the production decoder and packaged models without a microphone or user recordings.
set -euo pipefail
cd "${0:A:h:h}"
mkdir -p build/tests
tmp=$(mktemp -d "$PWD/build/tests/TinyASR.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
app="$tmp/Test.app/Contents"
mkdir -p "$app/MacOS"
tools/tinyasr.sh "$app/Resources"
xcrun swiftc -target arm64-apple-macos26.0 -swift-version 5 -O -parse-as-library \
  -import-objc-header build/tinyasr/include/tinyasr.h build/tinyasr/libtinyasr.a \
  Sources/TinyASR.swift Tests/TinyASRTests.swift -o "$app/MacOS/Test"

# Render the same mono/stereo AAC formats as SoundRecorder.
sample() {
  say -v "$2" -o "$tmp/$1.aiff" "$4"
  afconvert -f m4af -d aac@48000 -c "$3" "$tmp/$1.aiff" "$tmp/$1.m4a"
}
sample en Samantha 2 "Hello, this is a test of speech recognition. The weather is beautiful today and I am going to the park."
sample vi Linh 1 "Xin chào các bạn. Hôm nay là một ngày đẹp trời. Chúng ta cùng đi dạo trong công viên."
sample es Paulina 1 "Buenos días a todos. Esta tarde voy a visitar a mis amigos en el parque."
sample it Alice 1 "Buongiorno a tutti. Oggi è una bella giornata. Andiamo al parco con gli amici."
sample pt Luciana 1 "Bom dia a todos. Hoje é um lindo dia para passear no parque com os amigos."
sample silence Samantha 1 "[[slnc 3000]]"
echo "Invalid audio" > "$tmp/invalid.m4a"
"$app/MacOS/Test" "$tmp"
