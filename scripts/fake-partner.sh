#!/bin/bash
# Simulator testing helper: a pretend partner signs in to the local test server and joins
# the household with CODE. Usage: scripts/fake-partner.sh ABC234 [Name]
# Only talks to the local emulators (127.0.0.1), never to a real Firebase project.
set -euo pipefail
CODE="${1:?usage: fake-partner.sh CODE [Name]}"; NAME="${2:-Sam}"
A=http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1
R=$(curl -s -X POST "$A/accounts:signUp?key=demo" -H 'Content-Type: application/json' -d '{"returnSecureToken":true}')
T=$(echo "$R" | python3 -c 'import json,sys;print(json.load(sys.stdin)["idToken"])')
U=$(echo "$R" | python3 -c 'import json,sys;print(json.load(sys.stdin)["localId"])')
curl -s -o /dev/null -X PATCH "http://127.0.0.1:8080/v1/projects/demo-basket/databases/(default)/documents/users/$U" \
  -H "Authorization: Bearer $T" -H 'Content-Type: application/json' \
  -d "{\"fields\":{\"displayName\":{\"stringValue\":\"$NAME\"},\"householdId\":{\"nullValue\":null}}}"
curl -s -X POST http://127.0.0.1:5001/demo-basket/europe-west1/joinHousehold \
  -H "Authorization: Bearer $T" -H 'Content-Type: application/json' -d "{\"data\":{\"code\":\"$CODE\"}}"
echo
