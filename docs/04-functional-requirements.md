# 4. Functional requirements

The app has four screens: Sign in, Household setup, Lists, List detail, plus a Settings sheet.

### Design direction (inspired by Together)

The feel is calm and warm, not a utilitarian checklist: something you're happy to open in the supermarket. Take the mood, not the assets — no copying of Together's name, logo, icons or screenshots.

- **Palette:** warm cream background (around `#FAEFE6`), soft accent colours per list, generous whitespace; full dark-mode equivalent.
- **Typography:** a warm serif for screen titles and list names (e.g. New York, built into iOS) paired with SF Pro for items and controls.
- **Lists home:** cards, each with its own colour and SF Symbol icon, plus the unbought count.
- **Items:** quantity and note shown as quiet secondary text; bought items fade into a collapsed Done section.
- **Motion:** subtle spring animations and a light haptic on tick; no confetti, no badges shouting for attention.
- **Tone of copy:** short, friendly, never naggy ("All done — nice." on an empty list).
- **Notifications:** gentle by default — grouped, mutable per list, never about your own actions.

### Screens

1. **Sign in** — app name, one-line value prop, Sign in with Apple button.
2. **Household setup** — two buttons: Create household / Join with code. After creating, show the invite code with Share.
3. **Lists (home)** — lists sorted by user order; each row shows name, emoji/colour and unbought count. Add list button; swipe to rename/delete; drag to reorder.
4. **List detail** — sticky add field at the bottom; "To buy" section (newest first) and collapsed "Bought" section. Row shows name, quantity, note, and an avatar initial of who added it. Tap circle = bought; swipe left = delete; tap row = edit.
5. **Settings** — display name, partner's name and status, invite code (if partner not joined), notification toggles, sign out, delete account, privacy policy link, app version.

### Sync rules

- Firestore real-time listeners on the household's lists and on the open list's items.
- Firestore offline persistence enabled; all writes are optimistic.
- Conflict rule: last write wins per field (Firestore default). Bought toggles use server timestamps.
- Item IDs are generated on the client so offline adds never duplicate on retry.

### Notification rules

- Triggered server-side by a Cloud Function on item create and on `isBought` changing false → true.
- Recipient = every household member except the actor, who has the relevant toggle on and has not muted the list.
- Payload: title = list name, body = "\<Name> bought \<Item>" / "\<Name> added \<Item>", `thread-id` = list ID so iOS groups them, tapping opens that list.
- Grouping (Must): the function waits up to 60 s via a short debounce document before sending a combined message.
- Invalid FCM tokens returned by the send call are deleted from the user record.
- Un-buying, editing and deleting items do not notify.

### iPhone-native surfaces: widgets, reminders, quick actions

The app should be usable without opening it most of the time: the list lives on the home screen, lock screen and in notifications. Build every feature below on Apple's App Intents framework, so one "Add item" or "Mark bought" action powers widgets, notifications, Siri and Shortcuts at once.

| Surface | What it does | Priority |
| --- | --- | --- |
| Actionable notifications | Long-press a "Sam added Eggs" alert → **Mark bought** or **Open list**; a "bought" alert offers **Undo**; reply-style **Add item** text field from any notification | Must |
| Home-screen widget (small/medium/large) | Small: one list's unbought count. Medium/large: the top 4–8 items with tap-to-tick circles (interactive widget) and a "+" that opens quick add. User picks which list per widget | Must |
| Lock-screen widget | Unbought count for a chosen list; tap opens it | Should |
| Control Center / Action button control | "Quick add" control opens a single text field to add an item to the default list | Should |
| Siri and Shortcuts | "Add milk to Groceries in Basket", "What's on my shopping list?"; usable in Shortcuts automations | Should |
| Time-based reminders | Per list: "Remind me Saturday 10:00 if items are on Groceries" (local notification, skipped if list is empty) | Should |
| Location-based reminders | Per list, optional: "Remind me when I'm near Mercadona" (geofence on a saved place, max \~5 places, fires only if list has unbought items) | Could |
| Live Activity "I'm shopping" | Tap **Start shopping** → lock screen and Dynamic Island show items left, tick from there; partner gets "Sam is shopping at Groceries" so they can add last-minute items | Could |
| StandBy and Focus | Widgets render well in StandBy; Focus filter shows only chosen lists | Could |

**Rules that keep widgets fresh and trustworthy:**

- Widgets read a small cached copy of lists in a shared **App Group** container, written by the app whenever data changes.
- When a push arrives (partner bought/added), the app's **Notification Service Extension** updates that cache and asks iOS to refresh widgets, so the widget changes even if the app is closed.
- Taps in widgets, notifications, Siri and Control Center go through one shared intent that writes to Firestore with the signed-in user's credentials (shared securely via a Keychain access group), and sync the same way as taps in the app.
- If a widget write fails offline, it is queued and retried next time the app or extension runs; the widget shows the tick immediately.
- Widget privacy: an option to hide item names on the lock screen (show counts only).

### Tap-to-add catalog, family categories and restock reminders

The list should mostly build itself. Instead of typing, you tap emoji tiles; when you buy something you can say "bring this back in 8 days", and it reappears on the list by itself. The catalog covers nappies and formula as much as aubergines.

**1. Emoji item catalog (tap instead of type)**

- The add screen shows a grid of emoji tiles grouped by category, e.g. 🍆 Aubergine, 🥑 Avocado, 🥛 Milk, 🍼 Formula, 🧷 Nappies, 🧻 Toilet roll.
- Tap a tile = add to the current list. Tap again = quantity +1. Long-press = add a note or variant (e.g. "size 5", "Stage 2", a brand).
- Tiles already on the list show a tick, so you see at a glance what's covered.
- A search bar filters the grid; typing a new item creates a custom tile with an auto-suggested emoji you can change.
- "Frequent" row at the top: the household's 12 most-bought items.
- Pre-filled with about 150 common items (Spanish supermarket staples included), all editable and hideable.

**2. Family-friendly categories**

| Category | Example items |
| --- | --- |
| 👶 Baby | Nappies (with size), wipes, formula (with stage/brand), baby food pouches, bottles, teats, nappy cream, bibs |
| 🧒 Kids & toddler | Kids' yogurts, snacks, juice, fruit pouches, crayons, sun cream, plasters |
| 💊 Health & pharmacy | Children's paracetamol/ibuprofen, saline drops, thermometer covers, vitamins, adult medicines |
| 🥦 Fruit & veg | Aubergine, tomatoes, bananas, avocado, onions |
| 🥩 Meat & fish | Chicken, mince, salmon |
| 🧀 Dairy & eggs | Milk, cheese, butter, eggs |
| 🥖 Bakery & breakfast | Bread, cereal, jam |
| 🍝 Pantry | Pasta, rice, olive oil, tins |
| 🧊 Frozen | Peas, fish fingers, ice cream |
| 🥤 Drinks | Water, coffee, wine |
| 🧼 Household & cleaning | Washing powder, dishwasher tabs, bin bags |
| 🪥 Toiletries | Shampoo, toothpaste (kids + adult), razors |
| 🎁 Gifts & parties | Birthday presents, candles, wrapping paper |

Items inside a list are grouped by these categories so the shop is walked in one pass. The household can add, rename or hide categories.

**3. Restock reminders (the list rebuilds itself)**

- When you tick an item as bought, a small bar appears for 5 s: **Bring back in 3 · 7 · 10 · 14 days · Custom · No**. One tap sets it.
- The choice is remembered per item: next time you buy Nappies, the same interval is pre-selected (one tap to confirm, or it applies automatically if the user turns on "always restock").
- The item moves to a "Coming back" section showing the date (e.g. "🧷 Nappies · back Tue 14"). "Clear bought" never deletes these.
- On the due day (at 08:00 local time) the item returns to **To buy** with a 🔁 badge. If it's already on the list, nothing is duplicated.
- One gentle notification per day per household, not per item: "🔁 3 things are back on Groceries: 🧷 Nappies, 🍼 Formula, 🍆 Aubergine". Both partners get it (configurable).
- From the notification: **Open list** or **Snooze 2 days**.
- Could: after 3 purchases the app suggests a learned interval ("You buy formula about every 9 days — use that?").
- This replaces the need for weekly recurring lists (US-16), which becomes optional.

**How it works technically:** buying an item with an interval stores `restockAt` on the item. A scheduled Cloud Function `restockDueItems` runs hourly, moves due items back to To buy, and sends the grouped notification. Widgets and the "Frequent" row use the same catalog data.
