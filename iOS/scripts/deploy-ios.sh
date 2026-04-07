#!/bin/bash
# Deploy ClaudeUsageWidget to a connected iOS device (USB or WiFi)
set -euo pipefail

cd "$(dirname "$0")/.."

SCHEME="ClaudeUsageApp"
PROJECT="ClaudeUsageWidget.xcodeproj"
DERIVED_DATA="DerivedData/cli-build"
CONFIGURATION="${1:-Debug}"
DEVICE_NAME="${2:-}"

echo "==> Building $SCHEME ($CONFIGURATION)..."
xcodebuild \
	-project "$PROJECT" \
	-scheme "$SCHEME" \
	-configuration "$CONFIGURATION" \
	-derivedDataPath "$DERIVED_DATA" \
	-destination 'generic/platform=iOS' \
	-allowProvisioningUpdates \
	build

APP_PATH=$(find "$DERIVED_DATA/Build/Products/$CONFIGURATION-iphoneos" -name "*.app" -maxdepth 1 | head -1)

if [ -z "$APP_PATH" ]; then
	echo "ERROR: No .app found in build products"
	exit 1
fi

# Pick device — use name if provided, otherwise auto-select the first iPhone
if [ -n "$DEVICE_NAME" ]; then
	DEVICE_ID=$(xcrun devicectl list devices 2>/dev/null | grep -i "$DEVICE_NAME" | awk '{print $3}' | head -1)
	if [ -z "$DEVICE_ID" ]; then
		echo "ERROR: No device matching '$DEVICE_NAME' found"
		xcrun devicectl list devices
		exit 1
	fi
else
	DEVICE_ID=$(xcrun devicectl list devices 2>/dev/null | grep -i "iPhone" | awk '{print $3}' | head -1)
	if [ -z "$DEVICE_ID" ]; then
		echo "ERROR: No iPhone found. Available devices:"
		xcrun devicectl list devices
		exit 1
	fi
fi

echo "==> Installing $APP_PATH on device $DEVICE_ID..."
xcrun devicectl device install app --device "$DEVICE_ID" "$APP_PATH"

echo "==> Done!"
