# 3. Users, stories and scope

Two users, symmetrical permissions: whoever creates the household is the owner; the partner joins with a code. Both can do everything except delete the household (owner only).

### User stories and acceptance criteria

| ID | As a household member I want to… | Acceptance criteria |
| --- | --- | --- |
| US-1 | sign in with Apple | Given a fresh install, when I tap Sign in with Apple and approve, then I land on Create/Join household; reopening the app keeps me signed in. |
| US-2 | create a household and invite my partner | Tapping Invite shows a 6-character code and a share sheet; the code expires after 24 h or after one use. |
| US-3 | join with a code | Entering a valid code joins me and shows the household's lists within 2 s; an invalid/expired code shows a clear error. A household with 2 members rejects further joins. |
| US-4 | create, rename, reorder, delete lists | Changes appear on the partner's phone in < 2 s. Delete asks for confirmation and removes items too. |
| US-5 | add an item fast | Text field stays focused after adding so I can type several items in a row; optional quantity/note. Duplicate name in the same list (case-insensitive, not bought) shows "Already on list" and does not add. |
| US-6 | mark an item bought | One tap toggles bought; bought items move to a collapsed "Bought" section with who bought it and when. Undo available for 5 s. |
| US-7 | be notified when my partner buys or adds | Within 10 s, I get a push like "Sam bought Milk (Supermarket)" or "Sam added Eggs". I never get notified about my own actions. |
| US-8 | avoid notification spam | Multiple events from the same person on the same list within 60 s are grouped into one notification ("Sam bought 5 items"). |
| US-9 | control notifications | Settings toggles: notify on adds, notify on buys, per list mute. |
| US-10 | use it with no signal | I can add/tick items offline; they sync automatically on reconnect, with no duplicate items. |
| US-11 | clear bought items | "Clear bought" removes all bought items from a list after confirmation. |
| US-12 | delete my account | Settings → Delete account removes my user data and sign-in; if I'm the last member, the household is deleted too. |

**Added after reviewing Together:**

| ID | As a household member I want to… | Acceptance criteria |
| --- | --- | --- |
| US-13 | get autocomplete from our past items | Typing 2+ letters shows up to 5 suggestions ranked by how often and how recently we bought them; tapping one adds it with its last quantity/note. |
| US-14 | pick list templates on first launch | Onboarding offers tappable templates (Groceries, Baby & kids, Pharmacy, Household, Gifts & parties, IKEA); selected ones are created with a preset colour and icon; whole onboarding < 60 s. |
| US-15 | invite by link or QR | Invite screen shows a share link and a QR code; opening the link on my partner's iPhone opens the app and joins the household after sign-in. |
| US-16 | make a list recurring | A list can refresh weekly/biweekly/monthly: staples marked "recurring" return to To buy on that schedule. |
| US-17 | get a gentle pre-shop nudge | Optional reminder at a chosen day/time ("Shopping Saturday? 6 items on Groceries"); off by default. |

**Added for iPhone-native use:**

| ID | As a household member I want to… | Acceptance criteria |
| --- | --- | --- |
| US-18 | tick items from a home-screen widget | Tapping a circle on the medium/large widget marks the item bought within 1 s on the widget and syncs to the partner's phone like an in-app tap, including the push notification. |
| US-19 | act on a notification without opening the app | Long-press shows Mark bought / Undo / Open list; "Add item" accepts typed text and adds it to that list. |
| US-20 | see partner changes on my widget | Within 30 s of a partner change, my widget reflects it, even if the app hasn't been opened today. |
| US-21 | add items by voice | "Hey Siri, add bread to Groceries in Basket" adds the item and confirms by voice; works from the lock screen. |
| US-22 | get a reminder at a time or place | I can set a weekly time and/or a saved shop per list; I only get reminded if that list has unbought items. |
| US-23 | share live shopping status | Starting a shopping trip shows a Live Activity for me and notifies my partner once; it ends automatically after 2 h or when the list is empty. |

**Added for family use and restocking:**

| ID | As a household member I want to… | Acceptance criteria |
| --- | --- | --- |
| US-24 | add items by tapping emoji tiles | The add screen shows the catalog grouped by category; tapping a tile adds it in one tap; items already on the list show a tick; adding 10 items takes under 15 s. |
| US-25 | set a restock reminder when I buy | Ticking an item shows Bring back in 3/7/10/14 days/Custom/No for 5 s; the last choice for that item is pre-selected. |
| US-26 | have restocked items come back automatically | On the due day the item reappears in To buy with a 🔁 badge, without duplicates, and both of us get one grouped notification per day. |
| US-27 | use family-friendly categories and variants | Baby, Kids, Health categories exist out of the box; items like Nappies and Formula remember their size/stage/brand so we always buy the right one. |
| US-28 | get a suggested restock interval | After 3 purchases of an item, the app proposes the average interval; accepting saves it as that item's default. |

### Scope (MoSCoW)

| Priority | Features |
| --- | --- |
| Must (MVP) | US-1 to US-7, US-8 grouping, US-9 settings, US-10, US-11, US-12, US-18, US-19, US-20, US-24 emoji catalog, US-25 + US-26 restock reminders, US-27 family categories, list colour + icon, warm visual design (section 4) |
| Should | US-13 autocomplete, US-14 templates, US-15 link/QR invite, US-21 Siri, US-22 time reminders, lock-screen widget, Control Center quick add, swipe actions, haptics, app icon badge |
| Could | US-28 learned intervals, US-16 recurring lists (mostly replaced by restock), US-17 pre-shop nudge, US-22 location reminders, US-23 Live Activity, StandBy/Focus filters, Spanish + Catalan localisation |
| Won't (v1) | Prices, recipes, barcode scan, >2 members, Android, Apple Watch, guest mode, paid tiers |
