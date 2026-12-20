#!/usr/bin/env bash
# Stops BudsControl and removes the app and its login agent.
set -euo pipefail

LABEL="io.github.gevichiatto.BudsControl"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
pkill -x BudsControl 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -rf "$HOME/Applications/BudsControl.app"
echo "BudsControl removed."
