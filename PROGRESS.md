# Basket — progress

_Last updated: 27 Dec 2026_

## Current phase

**Open source release:** the repo becomes a kit anyone can copy and run with their own accounts
(MIT licence, Richard's choice, 27 Dec 2026; not going on the public App Store). Code and guides are
written on branch `claude/nifty-wright-j65veq`. **Waiting for Richard:** test on his Mac, then merge.
Phases 0–5 are done; the two-phone check passed (Richard, 27 Dec 2026).

## Done

- Open source: README, `docs/SETUP.md`, CONTRIBUTING, SECURITY, MIT LICENSE; app name and all IDs moved
  to `Config/` (`scripts/setup.sh`), `scripts/deploy.sh`; generated Xcode project no longer in git.
- Delete account now asks for Apple confirmation and disconnects Sign in with Apple; if Apple fails,
  the person can still delete. **Written without Xcode: not yet compiled or run.**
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

1. On the Mac, once: `scripts/setup.sh Basket com.richardgiannetti.basket L494C2CUKG basket-app-57a1b`
2. Create the Sign in with Apple key and add it to Firebase (`docs/SETUP.md` step 5, "Account deletion").
3. Test the build, then say OK to merge to `main`.

## Next steps

1. On the Mac: `scripts/build.sh`, `scripts/test.sh`, then delete a test account on a real iPhone.
2. Merge to `main`; turn on private vulnerability reporting; add GitHub topics and screenshots.
3. Tag `phase-3-done` and `phase-5-done`. Upload a new TestFlight build with `scripts/release.sh`
   **before ~28 Jan 2027**, when build 4 expires.
4. GitHub release 1.0; draft an announcement if Richard wants one.

## Known gaps / decisions

- Long-press notification actions couldn't be driven from automation; Richard tests them by hand.
- Widget writes use Firestore's REST API (the full Firebase SDK is too heavy for widgets); the
  sign-in is shared through a Keychain access group, the list snapshot through the App Group.
- Not yet: "always restock" toggle; adding/renaming categories; US-28 learned intervals; US-14
  templates; Siri / Control Center / Live Activity (Should/Could, later).
- Simulator-only helpers: test sign-in, "Test: bring back now", `-boughtBarSeconds 60`,
  `scripts/fake-partner.sh`, `build/push-*.apns` with `xcrun simctl push`.

- Find the test iPhone's ID with `xcrun devicectl list devices`; install steps are in the
  `ios-build-run` skill.
