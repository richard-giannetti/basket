# Basket — working notes for Claude

Native iOS shared shopping list for a two-person household. Spec: `PRD.md` is an index; read only the
`docs/` section a task needs. Current status lives in `PROGRESS.md` — read it first every session.

## House rules (from Richard — always follow)

1. Explain things in plain English, in one or two sentences. Richard is not technical.
2. Before installing anything or changing the Mac, say in one sentence what it does and why.
3. When Richard is needed (a website, a login, a button, his iPhone), give numbered click-by-click
   steps and wait for him to say "done".
4. Work through the phases in `docs/07-build-plan.md` in order. Keep going alone inside a phase.
   At the end of each phase, stop and give a short checklist to test. Start the next phase only
   when Richard says it works. **For now Richard tests in the iOS Simulator panel inside the
   Claude app, not on his iPhone** (his choice, 30 Oct 2026). Move to the real iPhone when a
   feature can't be tested in the simulator (push notifications, two-phone sync) — ask him first.
5. Save progress with git after every working step (small commits, clear messages).
   Push every commit to GitHub (`origin main`) straight away, no need to ask (his choice, 26 Dec 2026).
   The repo is **public**: before each push, check the diff for secrets and personal details
   (emails, device IDs, family).
6. Keep `PROGRESS.md` to one page and update it before each stop.

## Stack

- Swift 6 / SwiftUI, `@Observable`, iOS 18 deployment target, iPhone only.
- Firebase iOS SDK via Swift Package Manager: FirebaseAuth, FirebaseFirestore, FirebaseMessaging.
- Sign in with Apple → Firebase Auth. Firestore with offline persistence. Cloud Functions 2nd gen,
  TypeScript, Node 22, region `europe-west1`. FCM → APNs for pushes.
- WidgetKit, App Intents, UserNotifications for the iPhone-native surfaces (Phase 3).
- Tests: Swift Testing for view models; `@firebase/rules-unit-testing` + emulators for rules/functions.

## Folder layout

```
project.yml            XcodeGen recipe — edit this; Basket.xcodeproj is generated and not in git
Config/                Basket.xcconfig (example values) + Local.xcconfig (your own IDs, git-ignored)
Basket/                app target: App/, Models/, Services/, Features/<Screen>/, Resources/
Shared/                code shared by app + extensions (intents, cache store, models)
BasketWidgets/         widget extension (Phase 3)
BasketNotificationService/  notification service extension (Phase 3)
BasketTests/           unit tests
functions/             Cloud Functions (TypeScript)
firestore.rules, firestore.indexes.json, firebase.json
docs/                  PRD sections · scripts/ helper scripts · .claude/ skills + agents
```

## Commands

- Regenerate project after changing `project.yml` or adding files: `xcodegen generate`
- Build for simulator (errors/warnings only): `scripts/build.sh`
- Unit tests (failures only): `scripts/test.sh`
- Emulators + rules/functions tests: `scripts/firebase-test.sh`
- Local test server for the simulator app: `scripts/emulators.sh` (run in background; Debug builds
  without `GoogleService-Info.plist` talk to it and show a "test user" sign-in button)
- Pretend partner joins a household on the local server: `scripts/fake-partner.sh CODE [Name]`
- Save your own app name and IDs: `scripts/setup.sh` (writes `Config/Local.xcconfig`)
- Deploy rules, indexes and functions to the real project in `Config/Local.xcconfig`: `scripts/deploy.sh`
  (Richard is logged in to the Firebase CLI). Debug builds use the real project when
  `Basket/Resources/GoogleService-Info.plist` exists; launch with `-useEmulator` for the local server.
- Java for the emulators comes from Homebrew (firebase-tools 16+ needs `openjdk@25`) — scripts add it
  to PATH themselves; do not edit `~/.zshrc`.

## Conventions

- The app name, bundle ID, Team ID and Firebase project come only from `Config/`; never hard-code them.
  In Swift use `AppConfig.displayName` and `AppIdentity.bundleID`.
- The repo is open source (MIT). Use made-up names (Sam, Alex) in examples and tests, and keep
  `README.md` and `docs/SETUP.md` true when setup steps change.
- All user-facing text goes through `Localizable.xcstrings` (English only for now).
- Item IDs are generated on the client (UUID) so offline retries never duplicate.
- Clients never write `memberIds` or `invites`; that goes through callable functions.
- Secrets never in git: `GoogleService-Info.plist`, `Config/Local.xcconfig`, `.p8` keys, `.env*` are git-ignored.
- Fix all compiler warnings before calling a step done. Keep build/test output to errors only
  (use the `build-runner` subagent or the scripts) to save context.
- Design: warm cream background `#FAEFE6`, New York serif titles, SF Pro body, per-list colour +
  SF Symbol, soft springs, light haptic on tick, full dark mode (see `design-system` skill).

## Skills and agents

Skills in `.claude/skills/`: ios-build-run, fix-build-errors, firebase-emulator-test, design-system,
widgets-intents, restock-catalog, phase-review, device-test-checklist, session-handoff,
testflight-release. Agents in `.claude/agents/`: build-runner (cheap, errors only), code-reviewer,
researcher.

## Identifiers

All built from `BASKET_BUNDLE_ID` in `Config/`:
- Extensions add `.widgets` and `.notificationservice`
- App Group: `group.<bundle ID>` · Keychain group: `<TeamID>.<bundle ID>.shared`
