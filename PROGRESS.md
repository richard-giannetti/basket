# Basket — progress

_Last updated: 30 Oct 2026_

## Current phase

**Phase 2 — Lists + items:** built and checked in the simulator. **Waiting for Richard** to run
the Phase 2 checklist and say "works". Testing stays in the simulator for now (his choice).

## Done

- Phase 2: lists home (colour + icon cards, "N to buy", create/edit/delete, drag to reorder);
  list detail (sticky add bar that keeps focus, "Already on list", items grouped by shop
  section, tap circle to tick, 5 s Undo + "Bring back in 3/7/10/14/Custom/No", Coming back,
  collapsed Bought with who/when, Clear bought, edit item sheet); emoji catalog sheet (152
  tiles, 14 family categories, Frequent row, search, add custom, long-press note/hide, ticks);
  restock returns at 08:00 with 🔁 (app + hourly `restockDueItems`); rules validate lists/items.
- Verified in the simulator: partner's item appeared in < 1.5 s; offline edits (server stopped)
  showed instantly and synced once, with no duplicates, when the server came back.
- Tests: 21 app unit tests, 47 backend tests (rules, functions, restock), zero warnings.
- Phase 1 (`phase-1-done`): sign-in, household, invite codes. Phase 0 (`phase-0-done`): scaffold.

## Waiting on Richard

1. Run the Phase 2 checklist in the simulator and say "works".
2. Xcode → Settings → Accounts: refresh so the paid team appears (Xcode still only shows the
   free Personal Team). Developer account approved 30 Oct 2026.

## Next steps

1. Tag `phase-2-done`; start Phase 3 (push notifications, actionable notifications, widgets).
2. Phase 3 needs the real setup: paid Team ID in `project.yml`, real Firebase project (Blaze +
   1 € budget alert), `GoogleService-Info.plist`, APNs key uploaded to Firebase, and a real
   iPhone (simulators can't receive real pushes reliably).

## Known gaps / decisions

- Not yet: grouped "3 things are back" restock notification (Phase 3); "always restock" toggle;
  adding/renaming categories (tiles can be hidden; categories can't yet); learned intervals
  (US-28, Could); list templates (US-14, Should).
- Typing in the add bar suggests catalog matches (start of US-13, Should).
- `createHousehold` also seeds the catalog and a "Groceries" list; `ensureCatalog` fills older
  households. Household doc stores `memberNames`. Node 22 for functions.
- Tests use their own emulator ports (`firebase.test.json`) so they run alongside the dev server.
- Simulator-only helpers: test sign-in, "Test: bring back now", `-boughtBarSeconds 60`,
  `scripts/fake-partner.sh`.

## Identifiers

- Bundle ID `com.richardgiannetti.basket` · App Group `group.com.richardgiannetti.basket`
- Apple Team ID: `L494C2CUKG` (Personal Team, temporary) · Firebase project: not created yet
