import { after, before, beforeEach, describe, it } from "node:test";
import assert from "node:assert/strict";
import { deleteApp, initializeApp, type App } from "firebase-admin/app";
import { getFirestore, type Firestore } from "firebase-admin/firestore";
import {
  composeBody, detectEvent, flushWindows, handleItemEvent, sendRestockNotices,
  type OutgoingPush, type Sender,
} from "../src/notify.js";

let app: App;
let db: Firestore;
let sent: OutgoingPush[];
let deadTokens: string[];
const sender: Sender = async (pushes) => {
  sent.push(...pushes);
  return pushes.filter((p) => deadTokens.includes(p.token)).map((p) => p.token);
};
const t0 = new Date("2026-11-10T10:00:00Z");
const at = (seconds: number) => new Date(t0.getTime() + seconds * 1000);
const added = (name: string) => ({ type: "added" as const, itemId: name.toLowerCase(), itemName: name });
const bought = (name: string) => ({ type: "bought" as const, itemId: name.toLowerCase(), itemName: name });

before(() => {
  app = initializeApp({ projectId: "demo-basket" }, "notify-test");
  db = getFirestore(app);
});

after(async () => {
  await deleteApp(app);
});

beforeEach(async () => {
  sent = [];
  deadTokens = [];
  await db.recursiveDelete(db.doc("households/h1"));
  await db.recursiveDelete(db.collection("users"));
  await db.doc("households/h1").set({ memberIds: ["ana", "rich"], memberNames: { ana: "Ana", rich: "Richard" } });
  await db.doc("households/h1/lists/l1").set({ name: "Supermarket" });
  await db.doc("users/ana").set({ displayName: "Ana", fcmTokens: ["ana-phone"] });
  await db.doc("users/rich").set({ displayName: "Richard", fcmTokens: ["rich-phone", "rich-ipad"] });
});

describe("detectEvent", () => {
  it("spots adds and false→true buys only", () => {
    assert.equal(detectEvent(undefined, { name: "Milk", isBought: false, addedBy: "ana" }, "i")?.event.type, "added");
    assert.equal(detectEvent({ isBought: false }, { name: "Milk", isBought: true, boughtBy: "ana" }, "i")?.actor, "ana");
    assert.equal(detectEvent({ isBought: true }, { name: "Milk", isBought: false }, "i"), null, "un-buying");
    assert.equal(detectEvent({ isBought: false, name: "Milk" }, { name: "Milk 2", isBought: false }, "i"), null, "edit");
    assert.equal(detectEvent({ isBought: false }, undefined, "i"), null, "delete");
    assert.equal(detectEvent({ isBought: true }, { name: "Milk", isBought: true, boughtBy: "ana" }, "i"), null, "already bought");
  });
});

describe("composeBody", () => {
  it("reads naturally", () => {
    assert.equal(composeBody("Ana", [added("Eggs")]), "Ana added Eggs");
    assert.equal(composeBody("Ana", [bought("Milk"), bought("Eggs")]), "Ana bought 2 items");
    assert.equal(composeBody("Ana", [added("Milk"), bought("Eggs"), bought("Jam")]), "Ana added 1 and bought 2 items");
  });
});

describe("handleItemEvent + flushWindows", () => {
  it("notifies the partner on every device, never the actor", async () => {
    await handleItemEvent(db, sender, "h1", "l1", "ana", bought("Milk"), t0);
    assert.deepEqual(sent.map((p) => p.token).sort(), ["rich-ipad", "rich-phone"]);
    const msg = sent[0].message as { notification: { title: string; body: string }; apns: { payload: { aps: Record<string, unknown> } } };
    assert.equal(msg.notification.title, "Supermarket");
    assert.equal(msg.notification.body, "Ana bought Milk");
    assert.equal(msg.apns.payload.aps["thread-id"], "l1");
    assert.equal(msg.apns.payload.aps.category, "ITEM_BOUGHT");
  });

  it("groups a burst into one summary after 60 s", async () => {
    for (const [i, name] of ["Milk", "Eggs", "Jam", "Rice", "Oil"].entries()) {
      await handleItemEvent(db, sender, "h1", "l1", "ana", bought(name), at(i * 5));
    }
    assert.equal(sent.length, 2, "only the first event goes out immediately (2 devices)");
    await flushWindows(db, sender, at(30));
    assert.equal(sent.length, 2, "window still open at 30 s");
    await flushWindows(db, sender, at(61));
    assert.equal(sent.length, 4);
    const body = (sent[3].message as { notification: { body: string } }).notification.body;
    assert.equal(body, "Ana bought 5 items");
    const collapse = (m: OutgoingPush) => (m.message as { apns: { headers: Record<string, string> } }).apns.headers["apns-collapse-id"];
    assert.equal(collapse(sent[3]), collapse(sent[0]), "summary replaces the first alert");
  });

  it("added then bought within seconds ends as 'bought'", async () => {
    await handleItemEvent(db, sender, "h1", "l1", "ana", added("Milk"), t0);
    await handleItemEvent(db, sender, "h1", "l1", "ana", bought("Milk"), at(3));
    await flushWindows(db, sender, at(61));
    const last = sent[sent.length - 1].message as { notification: { body: string } };
    assert.equal(last.notification.body, "Ana bought Milk");
  });

  it("a single event sends nothing extra when the window closes", async () => {
    await handleItemEvent(db, sender, "h1", "l1", "ana", added("Milk"), t0);
    await flushWindows(db, sender, at(61));
    assert.equal(sent.length, 2);
  });

  it("starts a new window after 60 s", async () => {
    await handleItemEvent(db, sender, "h1", "l1", "ana", added("Milk"), t0);
    await handleItemEvent(db, sender, "h1", "l1", "ana", added("Eggs"), at(70));
    assert.equal(sent.length, 4);
  });

  it("respects the add/buy toggles and muted lists", async () => {
    await db.doc("users/rich").update({ notifyOnAdd: false });
    await handleItemEvent(db, sender, "h1", "l1", "ana", added("Milk"), t0);
    assert.equal(sent.length, 0);
    await handleItemEvent(db, sender, "h1", "l1", "ana", bought("Eggs"), at(120));
    assert.equal(sent.length, 2);
    await db.doc("users/rich").update({ mutedListIds: ["l1"] });
    await handleItemEvent(db, sender, "h1", "l1", "ana", bought("Jam"), at(240));
    assert.equal(sent.length, 2);
  });

  it("removes tokens FCM reports as dead", async () => {
    deadTokens = ["rich-ipad"];
    await handleItemEvent(db, sender, "h1", "l1", "ana", added("Milk"), t0);
    assert.deepEqual((await db.doc("users/rich").get()).get("fcmTokens"), ["rich-phone"]);
  });
});

describe("sendRestockNotices", () => {
  it("sends one notice per household per day to both of you", async () => {
    const back = [
      { householdId: "h1", listId: "l1", itemName: "Nappies" },
      { householdId: "h1", listId: "l1", itemName: "Formula" },
    ];
    await sendRestockNotices(db, sender, back, t0);
    assert.equal(sent.length, 3, "Ana's phone + Richard's two devices");
    assert.match((sent[0].message as { notification: { body: string } }).notification.body, /2 things are back on Supermarket: Nappies, Formula/);
    await sendRestockNotices(db, sender, back, at(3600));
    assert.equal(sent.length, 3, "not again the same day");
  });
});
