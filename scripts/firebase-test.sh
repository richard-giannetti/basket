#!/bin/bash
# Run security-rules and Cloud Functions tests inside the Firebase emulators.
# Prints only failures and a verdict. Uses its own ports (firebase.test.json) so it can run
# while scripts/emulators.sh is serving the simulator app.
set -uo pipefail
source "$(dirname "$0")/_common.sh"
cd "$ROOT"
[ -d functions/node_modules ] || (cd functions && npm ci --silent)
(cd functions && npm run build --silent) || { echo "FUNCTIONS BUILD FAILED"; exit 1; }
LOG="$ROOT/build/firebase-test.log"; mkdir -p "$ROOT/build"
TEST_AUTH_PORT=9199 TEST_FIRESTORE_PORT=8180 TEST_FUNCTIONS_PORT=5101 \
  firebase emulators:exec --config firebase.test.json --only auth,firestore,functions --project demo-basket \
  "cd functions && npm test --silent" >"$LOG" 2>&1
STATUS=$?
grep -E '^# (pass|fail) |not ok|AssertionError|Error:' "$LOG" | head -40
[ $STATUS -eq 0 ] && echo "FIREBASE TESTS OK" || echo "FIREBASE TESTS FAILED — full log: build/firebase-test.log"
exit $STATUS
