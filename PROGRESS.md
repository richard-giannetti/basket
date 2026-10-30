# Basket — progress

_Last updated: 30 Oct 2026_

## Current phase

**Phase 5 — TestFlight:** Basket 1.0 (build 4) uploaded to App Store Connect as
"Basket – Family List" (app id 6828925396), 30 Oct 2026. **Waiting for Richard:** partner accepts the
App Store Connect invite (Admin), both added to the "Family" internal TestFlight group, build
"Ready to Test", both install via TestFlight. Then the two-phone check (open since Phase 3).

## Done

- Phase 5: `scripts/release.sh` (bumps build number, archives, uploads; `--archive-only` to test);
  `scripts/ExportOptions.plist`; version 1.0; every target pinned to iPhone-only (upload failed
  first because extensions defaulted to iPhone+iPad). Phase 4 tagged `phase-4-done`.

- Phase 4: Delete account (server `deleteAccount` + Settings with clear warning; partner keeps
  the household and becomes owner, last member deletes everything incl. invites; 3 tests);
  Privacy and Help screens inside Settings (nothing published on the web — Richard's choice,
  TestFlight-only; web versions kept in `site/` with a README for a future App Store release);
  privacy manifests for app, widget, notification extension; icon dark + tinted variants;
  large-text fixes (primer sheet scrolls, buttons wrap, list cards stack); VoiceOver check.

- Phase 3 server: `onItemWritten` (adds and false→true buys only; never the actor; add/buy
  toggles; per-list mute; first event sent at once, burst within 60 s → one summary that
  replaces it; dead tokens pruned), `flushNotificationWindows` (every minute), daily grouped
  restock notice, `sendTestNotification`. 58 backend tests incl. an end-to-end trigger test.
- Phase 3 app: permission primer after household setup; FCM token on user record (removed on
  sign-out); actions Mark bought / Undo / Open list / Add item (text) / Snooze 2 days; tap opens
  the list; Settings toggles + test notification; list ··· → Mute; `basket://list/<id>` links.
- Widget (small/medium/large + lock-screen circular/rectangular): pick a list, tap a circle to
  tick (saves straight to Firestore via REST, queues offline and the app retries), "+" opens list.
  Notification service extension updates the widget from each push.
- Verified in simulator: primer + iOS prompt, simulated push grouped by list, deep link, widget
  shows live list, widget tick saved to server, offline widget tick queued then sent by the app.
- Phases 0–2 tagged `phase-0-done` … `phase-2-done`.

## Waiting on Richard

1. Partner accepts invite → add them to the Family TestFlight group → both install via TestFlight.
2. Tell Claude when ready for the two-phone check.

## Next steps

1. Two-phone check on TestFlight builds: join with code, adds/buys notify the other phone
   (aim 20/20), never yourself, grouping, long-press actions, widget updates from a push.
2. Tag `phase-3-done` and `phase-5-done`. TestFlight builds expire after 90 days: re-run
   `scripts/release.sh` before ~28 Jan 2027.

## Known gaps / decisions

- Long-press notification actions couldn't be driven from automation; Richard tests them by hand.
- Delete account doesn't yet revoke the Sign in with Apple token (App Store rule 5.1.1(v)); it needs
  Apple key setup in Firebase → Authentication → Apple. Not required for TestFlight-only v1.
- Widget writes use Firestore's REST API (the full Firebase SDK is too heavy for widgets); the
  sign-in is shared through a Keychain access group, the list snapshot through the App Group.
- Not yet: "always restock" toggle; adding/renaming categories; US-28 learned intervals; US-14
  templates; Siri / Control Center / Live Activity (Should/Could, later).
- Simulator-only helpers: test sign-in, "Test: bring back now", `-boughtBarSeconds 60`,
  `scripts/fake-partner.sh`, `build/push-*.apns` with `xcrun simctl push`.

## Identifiers

- Bundle IDs `com.richardgiannetti.basket` (+ `.widgets`, `.notificationservice`)
- App Group `group.com.richardgiannetti.basket` · Keychain group `<TeamID>.com.richardgiannetti.basket.shared`
- Apple Team ID: `L494C2CUKG` (paid — confirmed by device signing) · Firebase project `basket-app-57a1b`
  (Blaze, Firestore in europe-west1 — recreated there 30 Oct after it was first made in nam5)
- Test iPhone is registered; find its ID with `xcrun devicectl list devices`
- Install on iPhone: build with `-destination 'id=<UDID>' -allowProvisioningUpdates` (run in a
  Terminal tab the first time so macOS can ask for keychain access), then
  `xcrun devicectl device install app --device <UDID> build/DerivedData/Build/Products/Debug-iphoneos/Basket.app`
