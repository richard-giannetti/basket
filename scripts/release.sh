#!/bin/bash
# Archive Basket and upload it to App Store Connect for TestFlight.
# Bumps CURRENT_PROJECT_VERSION in project.yml first (every upload needs a new build number).
# Prints only errors and the result.
set -uo pipefail
source "$(dirname "$0")/_common.sh"
cd "$ROOT"
[ -f Basket/Resources/GoogleService-Info.plist ] || { echo "Missing GoogleService-Info.plist"; exit 1; }
[ -n "$(local_setting BASKET_BUNDLE_ID)" ] && [ -n "$(local_setting DEVELOPMENT_TEAM)" ] \
  || { echo "Bundle ID or Team ID missing. Run scripts/setup.sh first."; exit 1; }
BUILD=$(grep -E '^\s+CURRENT_PROJECT_VERSION:' project.yml | head -1 | sed -E 's/.*"([0-9]+)".*/\1/')
NEXT=$((BUILD + 1))
sed -i '' -E "s/(CURRENT_PROJECT_VERSION: )\"$BUILD\"/\1\"$NEXT\"/" project.yml
xcodegen generate --quiet
echo "Build number $NEXT"
ARCHIVE="$ROOT/build/Basket.xcarchive"
rm -rf "$ARCHIVE" "$ROOT/build/export"
xcodebuild -project "$PROJECT" -scheme Basket -configuration Release -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" -allowProvisioningUpdates archive > build/archive.log 2>&1 \
  || { grep -E "error:" build/archive.log | awk '!s[$0]++' | head -20; echo "ARCHIVE FAILED — build/archive.log"; exit 1; }
echo "ARCHIVE OK"
[ "${1:-}" = "--archive-only" ] && exit 0
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath "$ROOT/build/export" \
  -exportOptionsPlist scripts/ExportOptions.plist -allowProvisioningUpdates > build/export.log 2>&1 \
  || { grep -iE "error" build/export.log | awk '!s[$0]++' | head -20; echo "UPLOAD FAILED — build/export.log"; exit 1; }
echo "UPLOAD OK — build $NEXT is processing in App Store Connect"
