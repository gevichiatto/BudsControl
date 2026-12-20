#!/usr/bin/env bash
# Renders the panel with sample data into docs/ (used by the README).
set -euo pipefail

cd "$(dirname "$0")/.."
swift build --product BudsControl
BUDSCONTROL_LANG="${BUDSCONTROL_LANG:-en}" "$(swift build --show-bin-path)/BudsControl" --render-preview docs
echo "Screenshots written to docs/"
