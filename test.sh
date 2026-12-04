#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
xcodegen generate -q

SIMULATOR_ID="$(xcrun simctl list devices available | awk -F '[()]' '/iPhone/ { print $2; exit }')"
if [[ -z "$SIMULATOR_ID" ]]; then
    echo "No available iPhone simulator found. Install an iOS Simulator runtime in Xcode, then try again." >&2
    exit 1
fi

xcodebuild -project FocusGate.xcodeproj -scheme FocusGate \
    -destination "platform=iOS Simulator,id=$SIMULATOR_ID" \
    -derivedDataPath .build/FocusGate \
    -quiet \
    -parallel-testing-enabled NO test
