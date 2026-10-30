# Basket — progress

_Last updated: 30 Oct 2026_

## Current phase

**Phase 4 — Polish + compliance:** built, deployed and installed on Richard's iPhone.
**Waiting for Richard** to (1) choose the contact email and OK publishing the privacy/help pages,
(2) run the Phase 4 checklist. Phase 3's two-phone check is still open (needs partner's iPhone).

## Done

- Phase 4: Delete account (server `deleteAccount` + Settings with clear warning; partner keeps
  the household and becomes owner, last member deletes everything incl. invites; 3 tests);
  privacy policy + help pages written in `site/` (Firebase Hosting, not yet published);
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

1. Contact email for the privacy/help pages, and OK to publish them at basket-app-57a1b.web.app.
2. Phase 4 checklist on the iPhone.
3. When convenient: partner's iPhone plugged in once (register UDID, install) for the two-phone test.

## Next steps

1. Two-phone test with the partner's iPhone (20 add/buy events; never notify yourself; widget
   updates from push via the service extension — not yet seen working).
2. Tag `phase-3-done`, then Phase 4 (delete account, privacy policy, accessibility, icon, polish).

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
