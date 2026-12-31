#!/bin/zsh
# Dựng ứng dụng vào build/Dockie.app. Thêm "install" để chép vào /Applications.
# FAST="-Onone -j8" ./build.sh: dựng nhanh để xem hình, không dùng để cài.
set -e
cd "${0:A:h}"
SDK=$(xcrun --sdk macosx --show-sdk-path)
OUT="$PWD/build"
mkdir -p "$OUT"
APP="$OUT/Dockie.app"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
tools/tinyasr.sh "$APP/Contents/Resources"
xcrun swiftc -sdk "$SDK" -target arm64-apple-macos26.0 -swift-version 5 ${=FAST:--O -wmo} -parse-as-library \
  -import-objc-header build/tinyasr/include/tinyasr.h build/tinyasr/libtinyasr.a Sources/*.swift -o "$APP/Contents/MacOS/Dockie"
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>app.dockie.mac</string>
<key>CFBundleName</key><string>Dockie</string>
<key>CFBundleDisplayName</key><string>Dockie</string>
<key>CFBundleExecutable</key><string>Dockie</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.2</string>
<key>CFBundleVersion</key><string>12</string>
<key>CFBundleDevelopmentRegion</key><string>vi</string>
<key>LSMinimumSystemVersion</key><string>26.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSAppleEventsUsageDescription</key><string>Dockie cần quyền này để xem bài đang phát, điều khiển trình phát và dọn Thùng rác.</string>
<key>NSMicrophoneUsageDescription</key><string>Dockie dùng micro khi bạn bấm ghi âm hoặc quay video kèm micro.</string>
<key>NSCalendarsFullAccessUsageDescription</key><string>Dockie hiện sự kiện kế tiếp của bạn trên dock.</string>
<key>NSDownloadsFolderUsageDescription</key><string>Dockie hiện các tệp mới nhất trong thư mục này.</string>
<key>NSDocumentsFolderUsageDescription</key><string>Dockie hiện các tệp mới nhất trong thư mục này.</string>
<key>NSDesktopFolderUsageDescription</key><string>Dockie hiện các tệp mới nhất trong thư mục này.</string>
</dict></plist>
P
if [[ ! -f $OUT/AppIcon.icns || Sources/App.swift -nt $OUT/AppIcon.icns ]]; then
  "$APP/Contents/MacOS/Dockie" --icon $OUT/icon.png
  rm -rf $OUT/i.iconset; mkdir -p $OUT/i.iconset
  for s in 16 32 128 256 512; do
    sips -z $s $s $OUT/icon.png --out $OUT/i.iconset/icon_${s}x${s}.png >/dev/null
    sips -z $((s*2)) $((s*2)) $OUT/icon.png --out $OUT/i.iconset/icon_${s}x${s}@2x.png >/dev/null
  done
  iconutil -c icns $OUT/i.iconset -o $OUT/AppIcon.icns; rm -rf $OUT/i.iconset
fi
cp $OUT/AppIcon.icns "$APP/Contents/Resources/"
cp -R Assets/*.lproj "$APP/Contents/Resources/"
cp Assets/shortcut/nhap-ghi-am.shortcut "$APP/Contents/Resources/"; cp -R Assets/pets "$APP/Contents/Resources/"; cp -R Assets/cast "$APP/Contents/Resources/"; cp Assets/fluent/LICENSE.txt "$APP/Contents/Resources/pets/LICENSE-fluent-emoji.txt"
xattr -cr "$APP"
# Ký bằng chứng chỉ có sẵn thì quyền đã cấp (Trợ năng, quay màn hình, micro) còn nguyên sau mỗi lần cài.
ID=${SIGN_ID:-$(security find-identity -v -p codesigning | awk '/Apple Development/ {print $2; exit}')}
codesign --force --timestamp=none --sign "${ID:--}" "$APP"
echo "Xong: $APP"
if [[ $1 == install ]]; then
  D="/Applications/Dockie.app"
  codesign --verify --strict --deep "$APP"
  # Sau khi cấp quyền ghi màn hình, Dockie có thể chạy với --panel capture.
  # Đợi ứng dụng lưu xong bản ghi và văn bản trước khi thay gói. Để --guard tự thoát.
  running='^/Applications/Dockie\.app/Contents/MacOS/Dockie( --panel [[:alnum:]]+)?$'
  if pgrep -f "$running" >/dev/null; then
    pkill -TERM -f "$running"
    while pgrep -f "$running" >/dev/null; do sleep 0.25; done
  fi
  backup=$(mktemp -d "$OUT/.install.XXXXXX")
  if [[ -e "$D" ]]; then mv "$D" "$backup/Dockie.app"; fi
  if ! ditto "$APP" "$D" || ! codesign --verify --strict --deep "$D" || ! open "$D"; then
    if [[ -e "$D" ]]; then mv "$D" "$backup/incomplete"; fi
    if [[ -e "$backup/Dockie.app" ]]; then mv "$backup/Dockie.app" "$D"; open "$D"; fi
    exit 1
  fi
  if [[ -e "$backup/Dockie.app" ]]; then trash "$backup/Dockie.app"; fi
  rmdir "$backup"
  echo "Đã cài vào /Applications/Dockie.app"
fi
