# 1. Summary and goals

Build a native iOS app (working name **Basket**) that lets two people in one household build shared shopping lists, see each other's changes in real time, and get a push notification whenever the other person adds or buys an item.

**Problem.** Today lists live in chat messages, notes or memory. Items get bought twice, forgotten, or bought by nobody because each person assumes the other did it.

**Job to be done.** "When one of us is at the shop, I want us both to see the same live list and know instantly what the other just bought or added, so we never double-buy or miss something."

### Goals

- One shared household with exactly two members in v1 (owner + partner).
- Multiple named lists (e.g. Supermarket, Pharmacy, Mercadona, IKEA).
- Changes sync to the other phone in under 2 seconds when both are online.
- A push notification to the other person on: item added, item marked bought.
- Works in a shop with poor signal (offline edits sync later).
- Installable on both iPhones via TestFlight, then the App Store.

### Non-goals (v1)

- Android, web, iPad-optimised layout, Apple Watch.
- Recipes, prices, budgets, barcode scanning, store aisle maps.
- Households larger than two people (the data model must not block it later).
- Ads, payments, analytics SDKs.

### North Star and success metrics

**North Star:** shopping trips completed with zero duplicate purchases.

| Metric | Target | How measured |
| --- | --- | --- |
| Sync latency (online) | < 2 s p95 | Manual test with two devices |
| Notification delivery | > 95% within 10 s | Test log of 20 add/buy events |
| Both people use it weekly | 4 of 4 weeks after launch | Self-report |
| Duplicate purchases | 0 per month | Self-report |
| Crash-free sessions | > 99% | Xcode Organizer / TestFlight crashes |
