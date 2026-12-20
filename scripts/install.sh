#!/usr/bin/env bash
# Builds the app, installs it to ~/Applications and starts it at every login.
set -euo pipefail

cd "$(dirname "$0")/.."
LABEL="io.github.gevichiatto.BudsControl"
DEST="$HOME/Applications/BudsControl.app"
AGENT="$HOME/Library/LaunchAgents/$LABEL.plist"
DOMAIN="gui/$(id -u)"

scripts/build-app.sh

launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
pkill -x BudsControl 2>/dev/null || true

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
rm -rf "$DEST"
cp -R build/BudsControl.app "$DEST"

cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key><string>$LABEL</string>
	<key>ProgramArguments</key><array><string>$DEST/Contents/MacOS/BudsControl</string></array>
	<key>RunAtLoad</key><true/>
	<key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
	<key>ProcessType</key><string>Interactive</string>
</dict>
</plist>
PLIST

launchctl bootstrap "$DOMAIN" "$AGENT"
echo "Installed to $DEST and started. Allow Bluetooth access if macOS asks."
