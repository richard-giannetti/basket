#!/bin/bash
# Start the local Firebase test server (Auth, Firestore, Functions) for the simulator app.
# Data is kept in emulator-data/ between runs. Stop with Ctrl-C.
set -uo pipefail
source "$(dirname "$0")/_common.sh"
cd "$ROOT"
(cd functions && npm run build --silent) || { echo "FUNCTIONS BUILD FAILED"; exit 1; }
mkdir -p emulator-data
exec firebase emulators:start --only auth,firestore,functions --project demo-basket \
  --import emulator-data --export-on-exit emulator-data
