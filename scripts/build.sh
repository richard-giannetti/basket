#!/bin/bash
# Build the app for the simulator. Prints only errors/warnings and a final verdict.
set -uo pipefail
source "$(dirname "$0")/_common.sh"
[ -f "$ROOT/project.yml" ] && (cd "$ROOT" && xcodegen generate --quiet >/dev/null)
LOG="$ROOT/build/build.log"; mkdir -p "$ROOT/build"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" \
  -destination "platform=iOS Simulator,name=$(sim_name)" \
  -derivedDataPath "$DERIVED" build >"$LOG" 2>&1
STATUS=$?
filter_issues <"$LOG"
[ $STATUS -eq 0 ] && echo "BUILD OK ($(grep -c 'warning:' "$LOG" | tr -d ' ') warning lines incl. packages)" || echo "BUILD FAILED — full log: build/build.log"
exit $STATUS
