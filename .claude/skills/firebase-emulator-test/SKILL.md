---
name: firebase-emulator-test
description: Run and write Firestore security-rules and Cloud Functions tests against the local Firebase emulators. Use when changing firestore.rules, functions/, or data model.
---

# Firebase emulator tests

- Run everything: `scripts/firebase-test.sh` → prints failures only and `FIREBASE TESTS OK/FAILED`.
- It uses the fake project id `demo-basket`, so nothing touches the real Firebase project and no
  login is needed. Java comes from `/opt/homebrew/opt/openjdk@21/bin` (script sets PATH).
- Tests live in `functions/test/` (mocha + `@firebase/rules-unit-testing` + firebase-functions-test
  or direct callable calls against the Functions emulator).

## Writing rules tests (do these BEFORE UI — PRD section 7)
- One `describe` per collection. Cover allowed AND denied for: owner, partner, stranger, signed-out.
- Must-haves from docs/05-architecture.md: users read/write own doc only; household/lists/items
  only for `memberIds`; clients can never change `memberIds`; `invites` unreadable/unwritable by
  clients; household delete is owner-only.
- Use `testEnv.withSecurityRulesDisabled()` to seed data.

## Functions
- TypeScript, 2nd gen, region `europe-west1`, Node 22. Callables: `createInvite`, `joinHousehold`,
  `deleteAccount`. Triggers: `onItemWritten`, scheduled `restockDueItems`.
- Test idempotency: calling twice / offline retries must not duplicate anything.
- Deploying to the real project (`firebase deploy --only functions,firestore`) needs Richard's
  login — ask first and give steps.
