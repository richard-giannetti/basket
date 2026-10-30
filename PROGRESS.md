# Basket — progress

_Last updated: 30 Oct 2026_

## Current phase

**Phase 1 — Sign-in + household:** built and checked in the simulator against the local test
server. **Waiting for Richard** to run the Phase 1 checklist in the simulator and say "works".
(Testing stays in the simulator for now; the real iPhone comes later — his choice.)

## Done

- Phase 1: Firestore security rules (members only; app can never change `memberIds` or read
  invites) + 21 rules tests. Cloud Functions `createHousehold`, `createInvite` (6 chars, no
  0/O/1/I, 24 h, one use), `joinHousehold` (expired/used/full/unknown codes) + 14 tests.
- Phase 1 app: Sign in with Apple screen (+ simulator-only test sign-in), name screen, create /
  join household, invite card with Share, home showing both members live, settings with sign out.
  13 unit tests, zero warnings. Two-person join verified live in the simulator.
- Phase 0 (tagged `phase-0-done`): XcodeGen project, Firebase SDK 13.1.1, warm design, app icon.
- Setup: Firebase CLI, Java 21, XcodeGen; CLAUDE.md, docs/ split, 10 skills, 3 agents, XcodeBuildMCP.

## Waiting on Richard

1. Run the Phase 1 checklist in the simulator and say "works".
2. Apple Developer Program approval email (signed up 30 Oct 2026 ~13:30; 24–48 h).

## Next steps

1. Richard confirms Phase 1 → tag `phase-1-done`, start Phase 2 (lists, items, emoji catalog,
   restock, offline).
2. When the developer account is approved: create the real Firebase project (Blaze + 1 € budget
   alert), add `GoogleService-Info.plist`, switch to the paid Team ID, test real Sign in with Apple.

## Known gaps / decisions

- Real Sign in with Apple is untested until the paid account exists (simulator uses test sign-in).
- Added a `createHousehold` callable (not in PRD's list) so clients never create households
  directly; it will also seed the emoji catalog in Phase 2. Added FirebaseFunctions package.
- Household doc stores `memberNames` so each person can see the other's name (user docs are private).
- If someone alone in their own household joins a partner's, their empty household is deleted.
- Node 22 for Cloud Functions (Node 20 is end-of-life). `.firebaserc` uses fake `demo-basket`.
- Free Personal Team `L494C2CUKG` for now. Firebase MCP comes from the Firebase plugin.
- Agents in `.claude/agents/` load from the next session; this session reviewed inline.

## Identifiers

- Bundle ID `com.richardgiannetti.basket` · App Group `group.com.richardgiannetti.basket`
- Apple Team ID: `L494C2CUKG` (Personal Team, temporary) · Firebase project: not created yet
