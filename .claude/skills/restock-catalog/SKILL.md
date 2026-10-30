---
name: restock-catalog
description: Emoji tap-to-add catalog, family categories and restock reminders (US-24 to US-28). Use when working on the add screen, catalog seed data, categories, the "Bring back in" bar, Coming back section, or the restockDueItems function.
---

# Catalog, categories and restock

Spec: docs/04-functional-requirements.md "Tap-to-add catalog…" and docs/05-architecture.md data model.

## Catalog seed
- 152 items + 14 categories live in `functions/src/catalogSeed.ts` (ids are slugs of the name;
  category ids `fruitveg`, `bakery`, `meatfish`, `dairy`, `pantry`, `frozen`, `drinks`, `baby`,
  `kids`, `health`, `toiletries`, `household`, `gifts`, `other`; sortIndex = shop order).
- `createHousehold` seeds them into `households/{id}/catalog` and `/categories`. Older households
  get them via the `ensureCatalog` callable. Adding seed items: append to catalogSeed.ts and bump
  `CATALOG_VERSION` there AND `Household.currentCatalogVersion` in the app.

## Add screen behaviour
- Tap tile = add (client UUID id, `catalogItemId` set). Tap again = quantity +1. Long-press = note/variant.
- Tiles on the list show a tick. Search filters; unknown text → custom tile with suggested emoji.
- "Frequent" row = top 12 by `purchaseDates.count`/recency.
- Duplicate check: same `nameLower`, not bought → "Already on list".

## Restock
- On tick: show bar for 5 s "Bring back in 3 · 7 · 10 · 14 days · Custom · No", preselect the
  catalog item's `defaultRestockDays`. Choosing sets `restockDays` + `restockAt` on the item and
  saves the default on the catalog item; append to `purchaseDates` (keep last 5).
- Item with `restockAt` sits in "Coming back"; "Clear bought" never deletes these.
- `restockDueItems` (scheduled hourly, europe-west1): items with `restockAt <= now` and local time
  past 08:00 → `isBought=false`, clear restockAt, set `restocked: true` (🔁 badge). Skip if an
  unbought item with the same `nameLower` exists. One grouped notification per household per day.
- Test with the emulator using a fake clock (pass `now` into the core function).
- The app also brings back due items itself when it sees them (`ListDetailModel.bringBackDueItems`),
  so the list is right at 08:00 even before the hourly server sweep. The emulator never runs
  scheduled functions: in the simulator use the list menu → "Test: bring back now".
- To test the 5 s undo/restock bar by hand, launch with `-boughtBarSeconds 60`.
