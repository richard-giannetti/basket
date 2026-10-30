# 6. Non-functional, privacy and App Store requirements

The App Store rejects most hobby apps for missing compliance items, not for bugs — so these are built in from day one.

### Non-functional

| Area | Requirement |
| --- | --- |
| Performance | Cold start < 1.5 s; adding an item shows on screen in < 100 ms |
| Reliability | No data loss when offline or force-quit; client-generated IDs |
| Accessibility | Dynamic Type, VoiceOver labels on every control, 44 pt tap targets, dark mode |
| Security | Firestore rules enforce membership; no secrets in the repo; App Check enabled (Should) |
| Cost | Stays within Firebase free quotas; 1 € budget alert on the Blaze plan |
| Privacy | No analytics, ads or tracking SDKs; only data needed for the app is stored |

### App Store checklist

- [ ] Apple Developer Program membership active.
- [ ] Bundle ID registered with Push Notifications and Sign in with Apple capabilities.
- [ ] In-app account deletion (US-12) — mandatory for apps with sign-in.
- [ ] Privacy policy URL in App Store Connect and in Settings.
- [ ] App Privacy "nutrition label": Name, User ID, user content (shopping items); linked to user; not used for tracking.
- [ ] Privacy manifest (`PrivacyInfo.xcprivacy`) — Firebase SDK includes its own; add the app's.
- [ ] Notification permission asked only after household setup, with a one-line explanation first.
- [ ] App icon 1024×1024, launch screen, screenshots for 6.9" and 6.5" iPhones.
- [ ] Review notes: a long-lived invite code to a demo household with a seeded partner, so the reviewer (signing in with their own Apple ID) can test sharing (the app is useless with one person, which is a common rejection reason).

### App Store listing assets (produced by Claude Code in Phase 4)

Everything Apple asks for on the App Store page is generated from the repo and kept in `store/`, so it can be regenerated after any design change.

| Asset | Spec | How it's made |
| --- | --- | --- |
| App name | Max 30 characters; must be unique on the App Store | Claude proposes 5 options; you check availability when creating the app record |
| Subtitle | Max 30 characters, e.g. "Shared family shopping lists" | Written by Claude, approved by you |
| Description | Up to 4,000 characters; first 3 lines matter most | Written from the PRD's features, plain and warm in tone |
| Promotional text | Max 170 characters; can be changed without a new review | Written by Claude |
| Keywords | Max 100 characters, comma-separated, no repeats of the name | Researched by Claude (shopping list, groceries, family, nappies, shared…) |
| Category | Primary: Shopping; secondary: Productivity | Set in App Store Connect |
| App icon | 1024×1024, no transparency; light, dark and tinted variants for current iOS | Claude drafts a simple, original emoji-style icon (e.g. a basket with two hearts) as a vector, exported to all variants; you can replace it with a designer's or an AI-image version |
| Screenshots | At least 3, up to 10, at the largest iPhone size (6.9"); Apple scales them for smaller phones | Claude adds a "demo mode" with realistic sample family lists, captures them automatically from the simulator, and adds a short caption above each (e.g. "Tap to add, no typing", "Know the moment it's bought", "Restocks itself") |
| App preview video | Optional, 15–30 s | Could: screen recording from the simulator |
| Privacy policy page | Public URL | Claude writes it and publishes it free on GitHub Pages |
| Support page | Public URL with a contact email | Same GitHub Pages site |
| App Privacy answers | Questionnaire in App Store Connect | Claude gives you the exact answers to click (data collected: name, user ID, user content; not used for tracking) |
| Age rating | Questionnaire | Claude gives the answers (no objectionable content → 4+) |
| Review notes | Free text + demo invite code | Claude writes them, including how the reviewer can test sharing |
| Localised listing | Spanish and Catalan versions of all the text | Could, together with app localisation |

**Acceptance criteria:** all assets exist in `store/`, pass Apple's size and character limits, show no real personal data (demo names only), and contain nothing copied from other apps' listings or artwork.
