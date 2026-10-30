---
name: widgets-intents
description: Build Basket's iPhone-native surfaces - App Intents, interactive widgets, actionable notifications, Notification Service Extension, App Group cache, Siri/Shortcuts, Control Center control. Use in Phase 3+ or when touching Shared/, BasketWidgets/ or BasketNotificationService/.
---

# Widgets and App Intents

Read docs/04-functional-requirements.md "iPhone-native surfaces" first.

## Architecture
- One set of intents in `Shared/Intents/`: `AddItemIntent`, `MarkBoughtIntent`, `OpenListIntent`.
  Widgets, notifications, Siri, Shortcuts and Control Center all call these — never duplicate logic.
- Intents write to Firestore with the signed-in user. Share Firebase Auth across app and
  extensions with a Keychain access group (`Auth.auth().useUserAccessGroup(...)`) and the same
  App Group `group.com.richardgiannetti.basket`.
- Widget data = small JSON cache in the App Group container (`SharedCacheStore`), written by the
  app on every snapshot change and by the Notification Service Extension on each push. After a
  write call `WidgetCenter.shared.reloadAllTimelines()`.
- Widget taps update the cache optimistically first (tick shows instantly), then write; failed
  writes go into a pending-writes queue in the App Group and are retried on next app/extension run.

## Gotchas
- Extensions have tight memory limits (NSE ~24 MB): keep Firestore out of the NSE; it only edits
  the cache from the push payload. Put enough data in the FCM payload (`listId`, `itemId`,
  `action`, `itemName`) for that.
- Interactive widgets: `Button(intent:)` / `Toggle(isOn:intent:)` only; no custom gestures.
- Pushes need `mutable-content: 1` for the NSE to run; categories for actions set via
  `UNNotificationCategory` with `UNTextInputNotificationAction` for "Add item".
- Every extension needs the App Group + keychain group entitlements and the paid team.
- Control Center controls (`ControlWidget`) need iOS 18 — fine for our target.
