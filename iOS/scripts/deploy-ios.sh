#!/bin/bash
# Deploy ClaudeUsageWidget to a connected iOS device
set -euo pipefail

cd "$(dirname "$0")/.."

SCHEME="ClaudeUsageApp"
PROJECT="ClaudeUsageWidget.xcodeproj"
DERIVED_DATA="DerivedData/cli-build"
CONFIGURATION="${1:-Debug}"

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

echo "==> Deploying $APP_PATH to device..."
ios-deploy --bundle "$APP_PATH"

echo "==> Done!"
