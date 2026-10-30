import { FieldValue, Timestamp, type Firestore } from "firebase-admin/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { getFirestore } from "firebase-admin/firestore";
import { defaultSender, sendRestockNotices } from "./notify.js";

/**
 * Moves "Coming back" items whose restockAt has passed back to To buy with a 🔁 badge
 * (US-26). If an unbought item with the same name is already on the list, the restock is
 * dropped instead so nothing is duplicated. Returns how many items came back per household
 * and list, for the grouped notification added in Phase 3.
 */
export async function runRestock(db: Firestore, now: Date) {
  const due = await db.collectionGroup("items").where("restockAt", "<=", Timestamp.fromDate(now)).get();
  const back: { householdId: string; listId: string; itemName: string }[] = [];

  for (const snap of due.docs) {
    const restored = await db.runTransaction(async (tx) => {
      const fresh = await tx.get(snap.ref);
      const item = fresh.data();
      if (!item || !item.isBought || !item.restockAt || item.restockAt.toMillis() > now.getTime()) return false;

      const twin = await tx.get(
        snap.ref.parent.where("nameLower", "==", item.nameLower).where("isBought", "==", false).limit(1),
      );
      if (!twin.empty) {
        tx.update(snap.ref, { restockAt: FieldValue.delete(), updatedAt: FieldValue.serverTimestamp() });
        return false;
      }
      tx.update(snap.ref, {
        isBought: false,
        restocked: true,
        restockAt: FieldValue.delete(),
        boughtBy: FieldValue.delete(),
        boughtAt: FieldValue.delete(),
        addedAt: Timestamp.fromDate(now),
        updatedAt: FieldValue.serverTimestamp(),
      });
      return true;
    });
    if (restored) {
      // Path: households/{householdId}/lists/{listId}/items/{itemId}
      const listRef = snap.ref.parent.parent!;
      back.push({
        householdId: listRef.parent.parent!.id,
        listId: listRef.id,
        itemName: snap.get("name") as string,
      });
    }
  }
  return back;
}

/** Hourly sweep; restockAt is set to 08:00 local time on the due day by the app. */
export const restockDueItems = onSchedule(
  { schedule: "every 60 minutes", timeZone: "Europe/Madrid" },
  async () => {
    const db = getFirestore();
    const now = new Date();
    const back = await runRestock(db, now);
    await sendRestockNotices(db, defaultSender(db), back, now);
  },
);
