import { FieldValue, Timestamp, type DocumentReference, type Firestore } from "firebase-admin/firestore";
import { getMessaging, type Message } from "firebase-admin/messaging";
import { onDocumentWritten } from "firebase-functions/v2/firestore";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { getFirestore } from "firebase-admin/firestore";

// Push notifications for "added" and "bought" (docs/04-functional-requirements.md
// "Notification rules"). The first event from a person on a list is sent right away (US-7,
// < 10 s). Further events within 60 s are collected in a window document and sent as one
// summary that replaces the first alert on the lock screen (same collapse id) (US-8).

export const WINDOW_MS = 60_000;

export type EventType = "added" | "bought";

export interface ItemEvent {
  type: EventType;
  itemId: string;
  itemName: string;
  emoji?: string;
}

interface UserDoc {
  displayName?: string;
  fcmTokens?: string[];
  notifyOnAdd?: boolean;
  notifyOnBuy?: boolean;
  notifyOnRestock?: boolean;
  mutedListIds?: string[];
}

export interface OutgoingPush {
  uid: string;
  token: string;
  message: Message;
}

/** Sends pushes and returns tokens FCM says are dead. Replaced in tests and the emulator. */
export type Sender = (pushes: OutgoingPush[]) => Promise<string[]>;

const DEAD_TOKEN_CODES = new Set([
  "messaging/registration-token-not-registered",
  "messaging/invalid-registration-token",
  "messaging/invalid-argument",
]);

export const fcmSender: Sender = async (pushes) => {
  if (pushes.length === 0) return [];
  const result = await getMessaging().sendEach(pushes.map((p) => p.message));
  return result.responses.flatMap((r, i) =>
    !r.success && r.error && DEAD_TOKEN_CODES.has(r.error.code) ? [pushes[i].token] : [],
  );
};

/** In the emulator FCM isn't available, so pushes are written to `debugOutbox` for tests. */
export function outboxSender(db: Firestore): Sender {
  return async (pushes) => {
    const batch = db.batch();
    for (const p of pushes) {
      batch.set(db.collection("debugOutbox").doc(), {
        uid: p.uid,
        token: p.token,
        message: JSON.parse(JSON.stringify(p.message)),
        at: FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    return pushes.filter((p) => p.token.startsWith("dead-")).map((p) => p.token);
  };
}

export function defaultSender(db: Firestore): Sender {
  return process.env.FUNCTIONS_EMULATOR === "true" ? outboxSender(db) : fcmSender;
}

/** What changed: an item was added, or went from not bought to bought. Nothing else notifies. */
export function detectEvent(
  before: Record<string, unknown> | undefined,
  after: Record<string, unknown> | undefined,
  itemId: string,
): { event: ItemEvent; actor: string } | null {
  if (!after) return null; // deleted
  const name = String(after.name ?? "");
  const emoji = typeof after.emoji === "string" ? after.emoji : undefined;
  if (!before) {
    if (after.isBought === true) return null;
    return { event: { type: "added", itemId, itemName: name, ...(emoji ? { emoji } : {}) }, actor: String(after.addedBy ?? "") };
  }
  if (before.isBought !== true && after.isBought === true && after.boughtBy) {
    return { event: { type: "bought", itemId, itemName: name }, actor: String(after.boughtBy) };
  }
  return null;
}

/** "Sam added Eggs" · "Sam bought 5 items" · "Sam added 2 and bought 3 items". */
export function composeBody(actorName: string, events: ItemEvent[]): string {
  const added = events.filter((e) => e.type === "added");
  const bought = events.filter((e) => e.type === "bought");
  const part = (verb: string, list: ItemEvent[]) =>
    list.length === 1 ? `${verb} ${list[0].itemName}` : `${verb} ${list.length} items`;
  if (added.length && bought.length) {
    return `${actorName} added ${added.length} and bought ${bought.length} item${bought.length === 1 ? "" : "s"}`;
  }
  return `${actorName} ${added.length ? part("added", added) : part("bought", bought)}`;
}

function wantsEvent(user: UserDoc, listId: string, type: EventType): boolean {
  if ((user.mutedListIds ?? []).includes(listId)) return false;
  return type === "added" ? user.notifyOnAdd !== false : user.notifyOnBuy !== false;
}

interface ListContext {
  householdId: string;
  listId: string;
  listName: string;
  actor: string;
  actorName: string;
  recipients: { uid: string; user: UserDoc }[];
}

async function loadContext(db: Firestore, householdId: string, listId: string, actor: string): Promise<ListContext | null> {
  const [household, list] = await Promise.all([
    db.doc(`households/${householdId}`).get(),
    db.doc(`households/${householdId}/lists/${listId}`).get(),
  ]);
  if (!household.exists || !list.exists) return null;
  const memberIds = (household.get("memberIds") as string[]) ?? [];
  const memberNames = (household.get("memberNames") as Record<string, string>) ?? {};
  const others = memberIds.filter((m) => m !== actor); // never notify yourself
  const users = await Promise.all(others.map((uid) => db.doc(`users/${uid}`).get()));
  return {
    householdId,
    listId,
    listName: String(list.get("name") ?? ""),
    actor,
    actorName: memberNames[actor] || "Your partner",
    recipients: users.filter((u) => u.exists).map((u) => ({ uid: u.id, user: u.data() as UserDoc })),
  };
}

function buildPushes(ctx: ListContext, events: ItemEvent[], collapseId: string): OutgoingPush[] {
  const pushes: OutgoingPush[] = [];
  for (const { uid, user } of ctx.recipients) {
    const wanted = events.filter((e) => wantsEvent(user, ctx.listId, e.type));
    if (wanted.length === 0) continue;
    const single = wanted.length === 1 ? wanted[0] : null;
    const category = single ? (single.type === "added" ? "ITEM_ADDED" : "ITEM_BOUGHT") : "ITEMS_GROUPED";
    for (const token of user.fcmTokens ?? []) {
      pushes.push({
        uid,
        token,
        message: {
          token,
          notification: { title: ctx.listName, body: composeBody(ctx.actorName, wanted) },
          data: {
            householdId: ctx.householdId,
            listId: ctx.listId,
            action: single?.type ?? "grouped",
            itemId: single?.itemId ?? "",
            itemName: single?.itemName ?? "",
            emoji: single?.emoji ?? "",
          },
          apns: {
            headers: { "apns-collapse-id": collapseId.slice(0, 64) },
            payload: {
              aps: { "thread-id": ctx.listId, category, "mutable-content": 1, sound: "default" },
            },
          },
        },
      });
    }
  }
  return pushes;
}

async function deliver(db: Firestore, sender: Sender, pushes: OutgoingPush[]) {
  const dead = await sender(pushes);
  if (dead.length === 0) return;
  // Invalid FCM tokens are removed from the user record.
  const byUser = new Map<string, string[]>();
  for (const p of pushes) if (dead.includes(p.token)) byUser.set(p.uid, [...(byUser.get(p.uid) ?? []), p.token]);
  await Promise.all(
    [...byUser].map(([uid, tokens]) =>
      db.doc(`users/${uid}`).update({ fcmTokens: FieldValue.arrayRemove(...tokens) }),
    ),
  );
}

function windowRef(db: Firestore, householdId: string, listId: string, actor: string): DocumentReference {
  return db.doc(`households/${householdId}/notifyWindows/${listId}_${actor}`);
}

/**
 * Handles one item event. Opens a 60 s window and sends immediately, or adds the event to an
 * open window for the summary that `flushWindows` sends when the window closes.
 */
export async function handleItemEvent(
  db: Firestore,
  sender: Sender,
  householdId: string,
  listId: string,
  actor: string,
  event: ItemEvent,
  now: Date,
) {
  const ref = windowRef(db, householdId, listId, actor);
  const opened = await db.runTransaction(async (tx) => {
    const win = await tx.get(ref);
    const start = win.get("windowStart") as Timestamp | undefined;
    if (win.exists && start && now.getTime() - start.toMillis() < WINDOW_MS) {
      tx.update(ref, { events: FieldValue.arrayUnion(event) });
      return null;
    }
    const collapseId = `${listId}_${actor}_${now.getTime()}`;
    tx.set(ref, { householdId, listId, actor, windowStart: Timestamp.fromDate(now), events: [event], sentCount: 1, collapseId });
    return collapseId;
  });
  if (!opened) return;
  const ctx = await loadContext(db, householdId, listId, actor);
  if (ctx) await deliver(db, sender, buildPushes(ctx, [event], opened));
}

/** Sends a summary for every window older than 60 s that collected more events, then closes it. */
export async function flushWindows(db: Firestore, sender: Sender, now: Date) {
  const cutoff = Timestamp.fromMillis(now.getTime() - WINDOW_MS);
  const due = await db.collectionGroup("notifyWindows").where("windowStart", "<=", cutoff).get();
  for (const win of due.docs) {
    const data = win.data() as { householdId: string; listId: string; actor: string; events: ItemEvent[]; sentCount: number; collapseId: string };
    await win.ref.delete();
    if (data.events.length <= data.sentCount) continue;
    // "Added then bought" collapses to the latest state per item.
    const latest = new Map<string, ItemEvent>();
    for (const e of data.events) latest.set(e.itemId, e);
    const ctx = await loadContext(db, data.householdId, data.listId, data.actor);
    if (ctx) await deliver(db, sender, buildPushes(ctx, [...latest.values()], data.collapseId));
  }
}

export const onItemWritten = onDocumentWritten(
  "households/{householdId}/lists/{listId}/items/{itemId}",
  async (event) => {
    const found = detectEvent(event.data?.before.data(), event.data?.after.data(), event.params.itemId);
    if (!found || !found.actor) return;
    const db = getFirestore();
    await handleItemEvent(db, defaultSender(db), event.params.householdId, event.params.listId, found.actor, found.event, new Date());
  },
);

export const flushNotificationWindows = onSchedule({ schedule: "every 1 minutes", timeZone: "Europe/Madrid" }, async () => {
  const db = getFirestore();
  await flushWindows(db, defaultSender(db), new Date());
});

/** One gentle notice per household per day when restocked items come back (US-26). */
export async function sendRestockNotices(
  db: Firestore,
  sender: Sender,
  back: { householdId: string; listId: string; itemName: string }[],
  now: Date,
  timeZone = "Europe/Madrid",
) {
  const day = now.toLocaleDateString("en-CA", { timeZone });
  const byHousehold = new Map<string, typeof back>();
  for (const b of back) byHousehold.set(b.householdId, [...(byHousehold.get(b.householdId) ?? []), b]);

  for (const [householdId, items] of byHousehold) {
    const householdRef = db.doc(`households/${householdId}`);
    const claimed = await db.runTransaction(async (tx) => {
      const h = await tx.get(householdRef);
      if (!h.exists || h.get("lastRestockNoticeDay") === day) return null;
      tx.update(householdRef, { lastRestockNoticeDay: day });
      return h;
    });
    if (!claimed) continue;
    const listId = items[0].listId;
    const list = await db.doc(`households/${householdId}/lists/${listId}`).get();
    const names = items.slice(0, 3).map((i) => i.itemName).join(", ");
    const more = items.length > 3 ? ` and ${items.length - 3} more` : "";
    const body = `🔁 ${items.length} thing${items.length === 1 ? " is" : "s are"} back on ${list.get("name") ?? "your list"}: ${names}${more}`;
    const users = await Promise.all(((claimed.get("memberIds") as string[]) ?? []).map((uid) => db.doc(`users/${uid}`).get()));
    const pushes: OutgoingPush[] = [];
    for (const u of users) {
      const user = u.data() as UserDoc | undefined;
      if (!user || user.notifyOnRestock === false) continue;
      for (const token of user.fcmTokens ?? []) {
        pushes.push({
          uid: u.id,
          token,
          message: {
            token,
            notification: { title: "Back on your list", body },
            data: { householdId, listId, action: "restock" },
            apns: { payload: { aps: { "thread-id": `restock-${householdId}`, category: "RESTOCK", sound: "default" } } },
          },
        });
      }
    }
    await deliver(db, sender, pushes);
  }
}

/** Settings → "Send test notification": pushes to the caller's own devices. */
export const sendTestNotification = onCall(async (req) => {
  if (!req.auth) throw new HttpsError("unauthenticated", "Please sign in first.");
  const db = getFirestore();
  const user = (await db.doc(`users/${req.auth.uid}`).get()).data() as UserDoc | undefined;
  const tokens = user?.fcmTokens ?? [];
  if (tokens.length === 0) {
    throw new HttpsError("failed-precondition", "This phone isn't registered for notifications yet. Allow notifications and try again.");
  }
  await deliver(db, defaultSender(db), tokens.map((token) => ({
    uid: req.auth!.uid,
    token,
    message: {
      token,
      notification: { title: "Basket", body: "Notifications are working. 🎉" },
      apns: { payload: { aps: { sound: "default" } } },
    },
  })));
  return { sent: tokens.length };
});
