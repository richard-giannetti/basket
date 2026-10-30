# 2. Key decisions and assumptions

The decisive requirement is reliable, visible push notifications with item names ("Ana bought Milk"). That rules out the simplest Apple-only backend and points to Firebase.

| Decision | Choice | Why | Rejected alternative |
| --- | --- | --- | --- |
| UI | SwiftUI, iOS 18+ (needed for Control Center controls; interactive widgets need 17+) | Native, least code, Claude Code handles it well | UIKit, Flutter, React Native |
| Backend | Firebase: Firestore + Auth + Cloud Functions + Cloud Messaging | Real-time sync, offline cache, server-side trigger sends visible pushes reliably | CloudKit sharing (see below) |
| Sign-in | Sign in with Apple only | No passwords; satisfies App Store login rules | Email/password, Google |
| Pairing | Invite link + QR code, with a 6-character code fallback, valid 24 h | Simple for two people, no contacts access | Share sheet links, QR |
| Distribution | TestFlight first, then App Store (public or unlisted) | Fastest path onto both phones | Ad-hoc / Xcode side-loading |

### Why not CloudKit (the "free, no server" option)

CloudKit sharing would sync lists for free. But Apple does not allow query subscriptions on the shared database, so you only get silent pushes. iOS throttles silent pushes, so "your partner bought milk" alerts would arrive late or not at all. It is the right fallback if notifications are dropped as a requirement.

### Compared to what?

Apple Reminders shared lists, Bring!, AnyList and OurGroceries already do shared lists, and several notify on changes. Building is worth it if you want full control, no ads/subscriptions, specific workflows, or the learning. The closest match is \[Together\](https://togethergrocery.app), whose calm design this app borrows from (section 4). Its free tier (3 lists, 1 collaborator) may already cover you; its site does not advertise per-item "bought" alerts, which remain this app's reason to exist. Try it for a week first to sharpen what you actually want.

### What must be true

- You have a Mac with the latest Xcode (Claude Code cannot build iOS apps without it).
- You enrol in the Apple Developer Program (99 USD/EUR per year) — required for push notifications, TestFlight and the App Store.
- Both of you use iPhones with iOS 18 or later.
- You accept a Firebase project on the pay-as-you-go Blaze plan (needed for Cloud Functions); at two users the cost should round to 0 €/month. Set a 1 € budget alert.
- You can host a one-page privacy policy (GitHub Pages or a Notion page is fine).
