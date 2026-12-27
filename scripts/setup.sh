#!/bin/bash
# Save the settings for your own copy of the app in Config/Local.xcconfig (ignored by git).
# Usage: scripts/setup.sh                                              asks four questions
#        scripts/setup.sh NAME BUNDLE_ID [TEAM_ID] [FIREBASE_PROJECT]   no questions
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=Config/Local.xcconfig

if [ $# -ge 2 ]; then
  NAME="$1"; BUNDLE="$2"; TEAM="${3:-}"; FIREBASE="${4:-}"
elif [ $# -eq 0 ]; then
  read -r -p "App name [Basket]: " NAME; NAME="${NAME:-Basket}"
  read -r -p "Bundle ID, e.g. com.yourname.basket: " BUNDLE
  read -r -p "Apple Team ID (Enter to skip, simulator only): " TEAM
  read -r -p "Firebase project ID (Enter to skip, simulator only): " FIREBASE
else
  sed -n '3,4p' "$0"; exit 1
fi

fail() { echo "$1" >&2; exit 1; }
# These characters have a special meaning in Xcode settings files.
case "$NAME" in ""|*'//'*|*'$'*|*$'\n'*) fail "The app name can't be empty or contain // or \$.";; esac
[[ "$BUNDLE" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ ]] \
  || fail "The bundle ID needs at least two parts, using only letters, numbers, dashes and dots."
[[ -z "$TEAM" || "$TEAM" =~ ^[A-Z0-9]{10}$ ]] || fail "The Team ID is 10 capital letters and numbers."
[[ -z "$FIREBASE" || "$FIREBASE" =~ ^[a-z][a-z0-9-]{4,28}[a-z0-9]$ ]] \
  || fail "That isn't a Firebase project ID. Find it in Firebase > Project settings."

if [ -f "$OUT" ]; then
  cp "$OUT" "$OUT.backup"
  echo "Your earlier settings are in $OUT.backup"
fi
cat > "$OUT" <<EOF
// Your settings. Written by scripts/setup.sh; not stored in git.
APP_DISPLAY_NAME = $NAME
BASKET_BUNDLE_ID = $BUNDLE
DEVELOPMENT_TEAM = $TEAM
FIREBASE_PROJECT_ID = $FIREBASE
EOF
echo "Saved $OUT"
if command -v xcodegen >/dev/null; then
  xcodegen generate --quiet
  echo "Basket.xcodeproj is ready"
else
  echo "Next: install XcodeGen (brew install xcodegen), then run: xcodegen generate"
fi
