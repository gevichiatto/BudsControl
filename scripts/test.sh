#!/usr/bin/env bash
# Runs the test suite. With only the Command Line Tools installed (no Xcode),
# SwiftPM does not find the Swift Testing macro plugin, so point it there.
set -euo pipefail

cd "$(dirname "$0")/.."
PLUGINS="$(xcode-select -p)/usr/lib/swift/host/plugins/testing"
if [[ "$(xcode-select -p)" == *CommandLineTools* && -d "$PLUGINS" ]]; then
    exec swift test -Xswiftc -plugin-path -Xswiftc "$PLUGINS" "$@"
fi
exec swift test "$@"
