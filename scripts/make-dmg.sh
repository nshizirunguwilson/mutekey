#!/bin/bash
# Packages build/MuteKey.app into build/MuteKey-<version>.dmg with an
# Applications shortcut, ready to attach to a GitHub release.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=$(defaults read "$(pwd)/build/MuteKey.app/Contents/Info" CFBundleShortVersionString)
DMG="build/MuteKey-${VERSION}.dmg"
STAGE="build/dmg-stage"

[ -d build/MuteKey.app ] || { echo "run scripts/make-app.sh first"; exit 1; }

rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
cp -R build/MuteKey.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"

hdiutil create -volname "MuteKey" -srcfolder "$STAGE" -ov -format UDZO "$DMG" -quiet
rm -rf "$STAGE"
echo "Built $DMG"
