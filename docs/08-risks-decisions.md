# 8. Risks, edge cases and open questions

The biggest risk is not code but maintenance: certificates, yearly fees, iOS updates and TestFlight expiry keep costing a little time forever.

### Risks (inversion: how this fails)

| Risk | Likelihood | Mitigation |
| --- | --- | --- |
| Notifications silently stop (expired token, APNs key issue) | Medium | Token refresh on every launch; prune invalid tokens; "Send test notification" button in Settings |
| App Store rejects a two-person app as too limited | Medium | Demo household in review notes; or stay on TestFlight |
| Forget to renew the developer membership → app disappears from the Store | Low | Calendar reminder 2 weeks before renewal |
| Firebase costs surprise | Very low | Budget alert at 1 €; no unbounded queries |
| Claude Code drifts from the spec | Medium | CLAUDE.md, one phase at a time, acceptance-criteria review prompt |
| Notification fatigue makes you mute it | Medium | Grouping (US-8), per-list mute, no notify on edits/deletes |

### Edge cases to handle

- Both tick the same item offline at once → last write wins, only one "bought" notification (function checks the false → true transition).
- Item added and bought within seconds → send only "bought" (or the grouped message).
- Partner deletes a list you have open → navigate back with a toast. Likewise, a widget showing an item the partner already bought is harmless: tapping re-checks Firestore and refreshes the widget. Location reminders ask for location permission only when switched on, and the app works fine if declined.
- Sign in with Apple "Hide my email" → never rely on email; ask for display name on first launch.
- Same person on two devices (iPhone + iPad later) → store multiple FCM tokens per user.
- Phone in Focus/Do Not Disturb → standard notification, no time-sensitive entitlement in v1.

### Decisions on open questions (30 Oct 2026)

- [x] **App name:** keep **Basket** as the working name for the whole build. Check the name is free on App Store Connect at release, and rename then if needed. Keep the display name in one place so renaming is a one-line change.
- [x] **Languages:** English only for v1. Still put every user-facing string in a String Catalog (Localizable.xcstrings) so Spanish can be added later without rework.
- [x] **Household size:** exactly 2 members (owner + partner), enforced in the security rules and the join flow. Keep `memberIds` as an array so the limit can be raised later.
- [x] **Distribution:** TestFlight internal testing only. No App Store review in v1, so Stage 5.2 and the App Store listing assets are deferred (Won't for now).
- [x] **Notifications:** on by default for both adds and buys. **Grouping moves from Should to Must:** several changes within 60 s become one message (e.g. "Sam added 3 items to Supermarket"). Each person can turn adds and buys off separately in Settings.
