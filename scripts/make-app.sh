#!/bin/bash
# Builds MuteKey.app into build/ and ad-hoc signs it.
set -euo pipefail
cd "$(dirname "$0")/.."

# Universal binary per the spec. Multi-arch builds land in
# .build/apple/Products/Release instead of .build/release.
swift build -c release --arch arm64 --arch x86_64
scripts/make-icon.sh
APP=build/MuteKey.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/apple/Products/Release/MuteKeyApp "$APP/Contents/MacOS/MuteKey"
cp build/MuteKey.icns "$APP/Contents/Resources/MuteKey.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>MuteKey</string>
    <key>CFBundleIdentifier</key><string>tech.wilsonn.MuteKey</string>
    <key>CFBundleName</key><string>MuteKey</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>MuteKey</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Built $APP"
