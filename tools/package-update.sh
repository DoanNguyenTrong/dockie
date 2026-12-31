#!/bin/zsh
# Package a previously built and signed Dockie.app. Nothing is uploaded.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/build/Dockie.app"
plist="$app/Contents/Info.plist"
[[ -f "$plist" ]] || { echo 'Run ./build.sh before packaging.' >&2; exit 1; }
codesign --verify --deep --strict "$app"
rule=$(codesign -d -r- "$app" 2>&1)
[[ $rule == *certificate* && $rule != *cdhash* ]] || {
    echo 'Updates require a certificate-signed build. Set SIGN_ID and rebuild.' >&2
    exit 1
}
id=$(plutil -extract CFBundleIdentifier raw "$plist")
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
version_pattern='^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?$'
[[ $id == app.dockie.mac && $version =~ $version_pattern ]] || {
    echo 'Expected app.dockie.mac with version X.Y or X.Y.Z.' >&2
    exit 1
}
temp=$(mktemp -d "$PWD/build/.package.XXXXXX")
trap 'rm -rf "$temp"' EXIT
file="Dockie-$version.zip"
ditto -c -k --sequesterRsrc --keepParent "$app" "$temp/$file"
ditto -x -k "$temp/$file" "$temp/check"
unpacked="$temp/check/Dockie.app"
codesign --verify --deep --strict "$unpacked"
cmp "$app/Contents/MacOS/Dockie" "$unpacked/Contents/MacOS/Dockie"
cmp "$plist" "$unpacked/Contents/Info.plist"
mv -f "$temp/$file" "build/$file"
echo "Verified build/$file for tag v$version"
