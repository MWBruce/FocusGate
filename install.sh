#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
xcodegen generate -q

DERIVED_DATA=".build/FocusGate"
APP_BUNDLE_ID="com.maxwellbruce.focusgate"

xcodebuild -project FocusGate.xcodeproj -scheme FocusGate \
    -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$DERIVED_DATA" \
    -quiet build

APP="$DERIVED_DATA/Build/Products/Debug-iphonesimulator/FocusGate.app"
SIMULATOR_IDS="$(xcrun simctl list devices booted | grep -E 'iPhone|iPad' | grep -oE '[0-9A-F-]{36}' || true)"

if [[ -z "$SIMULATOR_IDS" ]]; then
    echo "Build succeeded, but no booted iPhone or iPad simulator was found. Boot a simulator and run this script again." >&2
    exit 1
fi

while IFS= read -r id; do
    xcrun simctl install "$id" "$APP"
    xcrun simctl launch "$id" "$APP_BUNDLE_ID"
done <<< "$SIMULATOR_IDS"
