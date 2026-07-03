#!/bin/bash
# Renders the app icon and packs it into build/MuteKey.icns.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p build
swift scripts/make-icon.swift build/MuteKey.iconset
iconutil -c icns build/MuteKey.iconset -o build/MuteKey.icns
echo "Built build/MuteKey.icns"
