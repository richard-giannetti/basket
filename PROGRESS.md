# Basket — progress

_Last updated: 30 Oct 2026_

## Current phase

**Phase 3 — Notifications + widgets:** code done and checked in the simulator against the local
test server. **Waiting for Richard** to create the real Firebase project and the Apple push key,
so real notifications can be tested (the phase's "done when": 20/20 events notify the other phone).

## Done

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

1. Firebase project setup (steps 1–8 in chat): Blaze + 1 € alert, Firestore europe-west1, Apple
   sign-in on, iOS app registered, `GoogleService-Info.plist` in the Basket folder, Project ID.
2. Apple push key (.p8) created and uploaded to Firebase → Cloud Messaging (steps in chat).

## Next steps

1. Put the plist in `Basket/Resources/`, set `.firebaserc`, Richard runs `firebase login`, deploy
   rules + indexes + functions to europe-west1.
2. Real-push test: notification arrives on the partner's device, never the actor; widget updates
   from push (the simulator doesn't run the service extension for simulated pushes — unverified).
3. Phase 3 review → checklist → tag `phase-3-done`. Then Phase 4 (delete account, polish, compliance).

## Known gaps / decisions

- Long-press notification actions couldn't be driven from automation; Richard tests them by hand.
- Widget writes use Firestore's REST API (the full Firebase SDK is too heavy for widgets); the
  sign-in is shared through a Keychain access group, the list snapshot through the App Group.
- Not yet: "always restock" toggle; adding/renaming categories; US-28 learned intervals; US-14
  templates; Siri / Control Center / Live Activity (Should/Could, later).
- Simulator-only helpers: test sign-in, "Test: bring back now", `-boughtBarSeconds 60`,
  `scripts/fake-partner.sh`, `build/push-*.apns` with `xcrun simctl push`.

## Identifiers

- Bundle IDs `com.richardgiannetti.basket` (+ `.widgets`, `.notificationservice`)
- App Group `group.com.richardgiannetti.basket` · Keychain group `<TeamID>.com.richardgiannetti.basket.shared`
- Apple Team ID: `L494C2CUKG` (paid, per Richard 30 Oct 2026) · Firebase project: not created yet
