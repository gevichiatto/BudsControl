#!/usr/bin/env bash
# Builds BudsControl.app into ./build (release, ad-hoc signed).
set -euo pipefail

cd "$(dirname "$0")/.."
APP="build/BudsControl.app"

swift build -c release --product BudsControl
BIN="$(swift build -c release --show-bin-path)/BudsControl"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/BudsControl"
cp Resources/Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"

echo "Built $APP"
