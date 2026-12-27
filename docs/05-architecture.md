# 5. Technical architecture

SwiftUI app talks directly to Firestore; one Cloud Function turns item changes into pushes via Firebase Cloud Messaging (FCM), which hands them to Apple Push Notification service (APNs).

**Event flow for "Sam bought Milk":**

1. Sam taps the circle → app writes `isBought: true, boughtBy, boughtAt` to Firestore (instant locally, synced when online).
2. Your phone's live listener updates the list on screen.
3. Firestore trigger `onItemWritten` fires in Cloud Functions.
4. Function reads household members, filters out Sam and anyone with notifications off, sends via FCM.
5. FCM → APNs → your lock screen: "Supermarket — Sam bought Milk".

### Stack

| Layer | Choice |
| --- | --- |
| Language / UI | Swift 5.10+, SwiftUI, Observation (`@Observable`), iOS 18 deployment target; WidgetKit, App Intents, ActivityKit, UserNotifications, CoreLocation (region monitoring) |
| Packages | Firebase iOS SDK via Swift Package Manager: FirebaseAuth, FirebaseFirestore, FirebaseMessaging |
| Auth | Sign in with Apple → Firebase Auth (OAuthProvider "apple.com" with nonce) |
| Server | Cloud Functions for Firebase, 2nd gen, TypeScript, Node 20, region europe-west1 |
| Push | FCM with APNs Auth Key (.p8) uploaded to Firebase |
| Local dev | Firebase Emulator Suite (Auth, Firestore, Functions) |
| Tests | XCTest / Swift Testing for view models; `@firebase/rules-unit-testing` for security rules |

### Data model (Firestore)

```
users/{uid}
  displayName: string
  householdId: string | null
  fcmTokens: string[]
  notifyOnAdd: bool (default true)
  notifyOnBuy: bool (default true)
  mutedListIds: string[]
  createdAt: timestamp

households/{householdId}
  name: string
  ownerId: string
  memberIds: string[]   // max 2 in v1
  createdAt: timestamp

households/{householdId}/lists/{listId}
  name, iconSymbol, colorHex, sortIndex: number
  recurrence: none | weekly | biweekly | monthly, nextResetAt?
  createdBy, createdAt, updatedAt

households/{householdId}/lists/{listId}/items/{itemId}
  name: string, nameLower: string
  quantity: string?, note: string?
  isBought: bool, isRecurring: bool
  emoji: string, categoryId: string, catalogItemId?: string
  restockDays?: number, restockAt?: timestamp   // 'Coming back' when set
  addedBy, addedAt, boughtBy?, boughtAt?
  updatedAt

households/{householdId}/catalog/{itemId}   // emoji tiles, seeded with ~150 items
  name, emoji, categoryId, defaultListId?, variant?,
  defaultRestockDays?, purchaseDates: timestamp[] (last 5), hidden: bool

households/{householdId}/categories/{categoryId}
  name, emoji, sortIndex, hidden: bool

households/{householdId}/history/{nameLower}   // powers autocomplete
  name, count: number, lastQuantity?, lastNote?, lastUsedAt

invites/{code}
  householdId, createdBy, expiresAt, used: bool
```

### Security rules (must-haves)

- A user can read/write only their own `users/{uid}` doc.
- Household, lists and items: read/write only if `request.auth.uid in household.memberIds`.
- Joining happens through a callable Cloud Function `joinHousehold(code)` (validates code, expiry, member limit) — clients can never edit `memberIds` directly.
- `invites` are not readable by clients; created via callable `createInvite()`.

### Cloud Functions

| Function | Type | Purpose |
| --- | --- | --- |
| `createInvite` | Callable | Generates unique 6-char code (no 0/O/1/I), 24 h expiry |
| `joinHousehold` | Callable | Validates and adds caller to `memberIds`, marks invite used |
| `onItemWritten` | Firestore trigger | Detects add / bought transitions and sends FCM pushes |
| `deleteAccount` | Callable | Removes user doc, tokens, membership; deletes household if empty; deletes Auth user |

### Xcode project structure

```
Basket/
  App/            BasketApp.swift, AppDelegate.swift (push + FCM setup)
  Models/         User, Household, ShoppingList, Item (Codable)
  Services/       AuthService, HouseholdService, ListService, NotificationService
  Features/
    Onboarding/   SignInView, HouseholdSetupView
    Lists/        ListsView, ListsViewModel
    ListDetail/   ListDetailView, ListDetailViewModel, ItemRow
    Settings/     SettingsView
  Resources/      Assets, Localizable.xcstrings, GoogleService-Info.plist (git-ignored)
functions/        src/index.ts, package.json
BasketWidgets/    Widget extension: home/lock-screen widgets, Control Center control, Live Activity UI
BasketNotificationService/  Notification Service Extension: refreshes widget cache on push
Shared/           App Intents (AddItem, MarkBought, OpenList), cache store, models — used by app + extensions
firestore.rules, firestore.indexes.json, firebase.json
BasketTests/
```
