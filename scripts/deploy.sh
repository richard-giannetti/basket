#!/bin/bash
# Deploy the security rules, indexes and Cloud Functions to your own Firebase project.
# The project ID comes from Config/Local.xcconfig (scripts/setup.sh writes it).
set -euo pipefail
source "$(dirname "$0")/_common.sh"
cd "$ROOT"
PROJECT_ID="$(local_setting FIREBASE_PROJECT_ID)"
[ -n "$PROJECT_ID" ] || { echo "No Firebase project set. Run scripts/setup.sh first."; exit 1; }
[ -d functions/node_modules ] || (cd functions && npm ci)
echo "Deploying to $PROJECT_ID"
# --force also lets Firebase clean up old build images, which keeps storage costs down.
firebase deploy --only firestore:rules,firestore:indexes,functions --project "$PROJECT_ID" --non-interactive --force
