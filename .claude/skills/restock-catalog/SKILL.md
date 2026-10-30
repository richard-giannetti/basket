---
name: restock-catalog
description: Emoji tap-to-add catalog, family categories and restock reminders (US-24 to US-28). Use when working on the add screen, catalog seed data, categories, the "Bring back in" bar, Coming back section, or the restockDueItems function.
---

# Catalog, categories and restock

Spec: docs/04-functional-requirements.md "Tap-to-add catalog…" and docs/05-architecture.md data model.

## Catalog seed
- ~150 items in `Basket/Resources/CatalogSeed.json`: `{id, name, emoji, categoryId, variant?, defaultRestockDays?}`.
  Include Spanish supermarket staples and the Baby / Kids / Health items from the category table.
- 13 categories with fixed ids (`baby`, `kids`, `health`, `fruitveg`, `meatfish`, `dairy`,
  `bakery`, `pantry`, `frozen`, `drinks`, `household`, `toiletries`, `gifts`) and sortIndex = shop order.
- Seed into `households/{id}/catalog` and `/categories` once, when the household is created
  (in the createHousehold path), so both partners share edits.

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
