#!/bin/bash
# Run security-rules and Cloud Functions tests inside the Firebase emulators.
# Prints only failures and a verdict.
set -uo pipefail
source "$(dirname "$0")/_common.sh"
cd "$ROOT"
[ -d functions/node_modules ] || (cd functions && npm ci --silent)
(cd functions && npm run build --silent) || { echo "FUNCTIONS BUILD FAILED"; exit 1; }
LOG="$ROOT/build/firebase-test.log"; mkdir -p "$ROOT/build"
firebase emulators:exec --only auth,firestore,functions --project demo-basket \
  "cd functions && npm test --silent" >"$LOG" 2>&1
STATUS=$?
grep -E '✗|✘|failing|passing|Error:|AssertionError|FAIL|not ok' "$LOG" | head -40
[ $STATUS -eq 0 ] && echo "FIREBASE TESTS OK" || echo "FIREBASE TESTS FAILED — full log: build/firebase-test.log"
exit $STATUS
