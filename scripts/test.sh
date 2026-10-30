#!/bin/bash
# Run unit tests on the simulator. Prints only failures/errors and a verdict.
set -uo pipefail
source "$(dirname "$0")/_common.sh"
[ -f "$ROOT/project.yml" ] && (cd "$ROOT" && xcodegen generate --quiet >/dev/null)
LOG="$ROOT/build/test.log"; mkdir -p "$ROOT/build"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" \
  -destination "platform=iOS Simulator,name=$(sim_name)" \
  -derivedDataPath "$DERIVED" test >"$LOG" 2>&1
STATUS=$?
filter_issues <"$LOG"
[ $STATUS -eq 0 ] && echo "TESTS OK" || echo "TESTS FAILED — full log: build/test.log"
exit $STATUS
