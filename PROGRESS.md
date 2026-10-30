# Basket — progress

_Last updated: 30 Oct 2026_

## Current phase

**Phase 0 — Scaffold:** built and running in the Simulator panel. **Waiting for Richard** to run
the Phase 0 checklist in the simulator and say "works". (Testing is in the simulator for now;
the real iPhone comes later — his choice, 30 Oct 2026.)

## Done

- Phase 0: Xcode project (from `project.yml` via XcodeGen), Firebase iOS SDK 13.1.1 (Auth,
  Firestore, Messaging), warm cream home screen with light/dark mode, placeholder app icon,
  2 unit tests passing, zero warnings in our code.
- Phase 0: Firebase backend scaffold — `firebase.json`, locked-down `firestore.rules`, TypeScript
  Cloud Functions (Node 22, europe-west1) with a `ping` health check; 3 emulator tests passing.
- Setup: installed Firebase CLI 15.34.2, Java 21 (Homebrew, used only by project scripts), XcodeGen.
- Setup: CLAUDE.md, PRD split into `docs/`, 10 skills, 3 agents, XcodeBuildMCP 2.7.0 in `.mcp.json`.

## Waiting on Richard

1. Run the Phase 0 checklist in the simulator and say "works".
2. Apple Developer Program: Richard signed up on 30 Oct 2026 (~13:30); waiting for Apple's
   approval email (can take 24–48 h). Phase 1 needs it for Sign in with Apple.
3. Later: plug in iPhone + Developer Mode when we move to real-device testing.

## Next steps

1. Richard confirms Phase 0 works in the simulator.
2. Phase 1 needs from Richard: paid Developer account (Team ID), a Firebase project
   (Blaze plan + 1 € budget alert), and the `GoogleService-Info.plist` file.
3. Phase 1 build: rules tests first → `createInvite` / `joinHousehold` → Sign in with Apple →
   household setup screens.

## Known gaps / decisions

- Node 22 for Cloud Functions instead of Node 20 (Node 20 is end-of-life).
- Using the free Personal Team (`L494C2CUKG`) for now: fine for a blank app, but it can't do
  Sign in with Apple, push notifications or App Groups. Free-team installs expire after 7 days.
- `.firebaserc` points to the fake `demo-basket` project (emulator only) until the real one exists.
- The new agents in `.claude/agents/` load from the next session onward.
- Firebase MCP server is already provided by the Firebase plugin, so it wasn't added again.

## Identifiers

- Bundle ID `com.richardgiannetti.basket` · App Group `group.com.richardgiannetti.basket`
- Apple Team ID: `L494C2CUKG` (Personal Team, temporary) · Firebase project: not created yet
