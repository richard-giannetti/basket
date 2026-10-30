import { after, before, beforeEach, describe, it } from "node:test";
import assert from "node:assert/strict";
import { deleteApp, initializeApp, type App } from "firebase-admin/app";
import { getFirestore, Timestamp, type Firestore } from "firebase-admin/firestore";
import { runRestock } from "../src/restock.js";

// Uses the Admin SDK against the Firestore emulator (FIRESTORE_EMULATOR_HOST is set by emulators:exec).
let app: App;
let db: Firestore;
const now = new Date("2026-11-10T09:00:00Z");
const items = () => db.collection("households/h1/lists/l1/items");

function bought(name: string, restockAt?: Date) {
  return {
    name, nameLower: name.toLowerCase(), isBought: true, addedBy: "alice", boughtBy: "bob",
    boughtAt: Timestamp.fromDate(new Date("2026-11-01T10:00:00Z")),
    ...(restockAt ? { restockAt: Timestamp.fromDate(restockAt), restockDays: 7 } : {}),
  };
}

before(() => {
  app = initializeApp({ projectId: "demo-basket" }, "restock-test");
  db = getFirestore(app);
});

after(async () => {
  await deleteApp(app);
});

beforeEach(async () => {
  await db.recursiveDelete(db.doc("households/h1"));
});

describe("runRestock", () => {
  it("brings due items back to To buy with a badge", async () => {
    await items().doc("nappies").set(bought("Nappies", new Date("2026-11-10T07:00:00Z")));
    const back = await runRestock(db, now);
    assert.deepEqual(back, [{ householdId: "h1", listId: "l1", itemName: "Nappies" }]);
    const d = (await items().doc("nappies").get()).data()!;
    assert.equal(d.isBought, false);
    assert.equal(d.restocked, true);
    assert.equal(d.restockAt, undefined);
    assert.equal(d.boughtBy, undefined);
  });

  it("leaves items that are not due yet", async () => {
    await items().doc("formula").set(bought("Formula", new Date("2026-11-12T07:00:00Z")));
    assert.equal((await runRestock(db, now)).length, 0);
    assert.equal((await items().doc("formula").get()).get("isBought"), true);
  });

  it("does not duplicate an item already on the list", async () => {
    await items().doc("old").set(bought("Milk", new Date("2026-11-09T07:00:00Z")));
    await items().doc("new").set({ name: "milk", nameLower: "milk", isBought: false, addedBy: "alice" });
    assert.equal((await runRestock(db, now)).length, 0);
    const old = (await items().doc("old").get()).data()!;
    assert.equal(old.isBought, true);
    assert.equal(old.restockAt, undefined);
  });

  it("is safe to run twice", async () => {
    await items().doc("wipes").set(bought("Wipes", new Date("2026-11-10T07:00:00Z")));
    assert.equal((await runRestock(db, now)).length, 1);
    assert.equal((await runRestock(db, now)).length, 0);
  });
});
