import { after, before, beforeEach, describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { initializeTestEnvironment, type RulesTestEnvironment } from "@firebase/rules-unit-testing";
import { deleteApp, initializeApp, type FirebaseApp } from "firebase/app";
import { connectAuthEmulator, getAuth, signInAnonymously } from "firebase/auth";
import {
  collection, connectFirestoreEmulator, deleteDoc, doc, getDoc, getDocs, getFirestore, setDoc, Timestamp, updateDoc,
} from "firebase/firestore";
import { connectFunctionsEmulator, getFunctions, httpsCallable } from "firebase/functions";
import { ports } from "./ports.js";

// Talks to the Auth, Firestore and Functions emulators exactly like the iOS app does.
let env: RulesTestEnvironment;
const apps: FirebaseApp[] = [];

interface Person {
  uid: string;
  db: ReturnType<typeof getFirestore>;
  call: <T = Record<string, unknown>>(name: string, data?: unknown) => Promise<T>;
}

async function person(name: string): Promise<Person> {
  const app = initializeApp({ projectId: "demo-basket", apiKey: "demo-key" }, `${name}-${Math.random()}`);
  apps.push(app);
  const auth = getAuth(app);
  connectAuthEmulator(auth, `http://127.0.0.1:${ports.auth}`, { disableWarnings: true });
  const db = getFirestore(app);
  connectFirestoreEmulator(db, "127.0.0.1", ports.firestore);
  const fns = getFunctions(app, "europe-west1");
  connectFunctionsEmulator(fns, "127.0.0.1", ports.functions);
  const { user } = await signInAnonymously(auth);
  await setDoc(doc(db, `users/${user.uid}`), { displayName: name, householdId: null });
  return {
    uid: user.uid,
    db,
    call: async <T>(fn: string, data?: unknown) => (await httpsCallable(fns, fn)(data ?? {})).data as T,
  };
}

async function read(path: string) {
  let data: Record<string, unknown> | undefined;
  await env.withSecurityRulesDisabled(async (ctx) => {
    data = (await getDoc(doc(ctx.firestore(), path))).data();
  });
  return data;
}

async function expectError(promise: Promise<unknown>, code: string, text: RegExp) {
  await assert.rejects(promise, (err: { code: string; message: string }) => {
    assert.equal(err.code, `functions/${code}`);
    assert.match(err.message, text);
    return true;
  });
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-basket",
    firestore: { rules: readFileSync("../firestore.rules", "utf8"), host: "127.0.0.1", port: ports.firestore },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
});

after(async () => {
  await Promise.all(apps.map((a) => deleteApp(a)));
  await env.cleanup();
});

describe("createHousehold", () => {
  it("makes the caller owner and only member", async () => {
    const alice = await person("Alice");
    const { householdId } = await alice.call<{ householdId: string }>("createHousehold");
    const h = await read(`households/${householdId}`);
    assert.equal(h?.ownerId, alice.uid);
    assert.deepEqual(h?.memberIds, [alice.uid]);
    assert.deepEqual(h?.memberNames, { [alice.uid]: "Alice" });
    assert.equal((await read(`users/${alice.uid}`))?.householdId, householdId);
  });

  it("seeds the emoji catalog, categories and a Groceries list", async () => {
    const alice = await person("Alice");
    const { householdId } = await alice.call<{ householdId: string }>("createHousehold");
    let counts: number[] = [];
    let listName = "";
    await env.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      const [cats, items, lists] = await Promise.all(
        ["categories", "catalog", "lists"].map((c) => getDocs(collection(db, `households/${householdId}/${c}`))),
      );
      counts = [cats.size, items.size, lists.size];
      listName = lists.docs[0].get("name");
    });
    assert.equal(counts[0], 14);
    assert.ok(counts[1] >= 150, `catalog has ${counts[1]} items`);
    assert.equal(counts[2], 1);
    assert.equal(listName, "Groceries");
    const nappies = await read(`households/${householdId}/catalog/nappies`);
    assert.equal(nappies?.categoryId, "baby");
    assert.equal(nappies?.variant, "Size 4");
  });

  it("ensureCatalog fills in a household that has no catalog", async () => {
    const alice = await person("Alice");
    const { householdId } = await alice.call<{ householdId: string }>("createHousehold");
    await env.withSecurityRulesDisabled(async (ctx) => {
      await deleteDoc(doc(ctx.firestore(), `households/${householdId}/catalog/milk`));
      await updateDoc(doc(ctx.firestore(), `households/${householdId}`), { catalogVersion: 0 });
    });
    const { added } = await alice.call<{ added: number }>("ensureCatalog");
    assert.equal(added, 1);
    assert.equal((await read(`households/${householdId}/catalog/milk`))?.emoji, "🥛");
    const again = await alice.call<{ added: number }>("ensureCatalog");
    assert.equal(again.added, 0);
  });

  it("returns the same household when called twice", async () => {
    const alice = await person("Alice");
    const first = await alice.call<{ householdId: string }>("createHousehold");
    const second = await alice.call<{ householdId: string }>("createHousehold");
    assert.equal(first.householdId, second.householdId);
  });
});

describe("createInvite + joinHousehold", () => {
  it("lets the partner join with the code", async () => {
    const alice = await person("Alice");
    const bob = await person("Bob");
    const { householdId } = await alice.call<{ householdId: string }>("createHousehold");
    const { code, expiresAt } = await alice.call<{ code: string; expiresAt: string }>("createInvite");
    assert.match(code, /^[A-HJ-NP-Z2-9]{6}$/);
    const hours = (Date.parse(expiresAt) - Date.now()) / 3_600_000;
    assert.ok(hours > 23.9 && hours <= 24, `expires in ${hours} h`);

    const joined = await bob.call<{ householdId: string }>("joinHousehold", { code: code.toLowerCase() });
    assert.equal(joined.householdId, householdId);
    const h = await read(`households/${householdId}`);
    assert.deepEqual(h?.memberIds, [alice.uid, bob.uid]);
    assert.equal((h?.memberNames as Record<string, string>)[bob.uid], "Bob");
    assert.equal((await read(`users/${bob.uid}`))?.householdId, householdId);
    assert.equal((await read(`invites/${code}`))?.used, true);
  });

  it("is safe to retry a join", async () => {
    const alice = await person("Alice");
    const bob = await person("Bob");
    await alice.call("createHousehold");
    const { code } = await alice.call<{ code: string }>("createInvite");
    await bob.call("joinHousehold", { code });
    await bob.call("joinHousehold", { code });
  });

  it("rejects a used code", async () => {
    const alice = await person("Alice");
    const bob = await person("Bob");
    const mallory = await person("Mallory");
    await alice.call("createHousehold");
    const { code } = await alice.call<{ code: string }>("createInvite");
    await bob.call("joinHousehold", { code });
    await expectError(mallory.call("joinHousehold", { code }), "failed-precondition", /already been used/);
  });

  it("rejects a third member even with a fresh code", async () => {
    const alice = await person("Alice");
    const bob = await person("Bob");
    const mallory = await person("Mallory");
    await alice.call("createHousehold");
    const first = await alice.call<{ code: string }>("createInvite");
    const second = await alice.call<{ code: string }>("createInvite");
    await bob.call("joinHousehold", { code: first.code });
    await expectError(mallory.call("joinHousehold", { code: second.code }), "resource-exhausted", /already full/);
    await expectError(alice.call("createInvite"), "failed-precondition", /already has two people/);
  });

  it("rejects unknown and malformed codes", async () => {
    const bob = await person("Bob");
    await expectError(bob.call("joinHousehold", { code: "ZZZZZZ" }), "not-found", /doesn't exist/);
    await expectError(bob.call("joinHousehold", { code: "abc" }), "invalid-argument", /6 letters/);
  });

  it("rejects an expired code", async () => {
    const alice = await person("Alice");
    const bob = await person("Bob");
    const { householdId } = await alice.call<{ householdId: string }>("createHousehold");
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "invites/EXP234"), {
        householdId,
        createdBy: alice.uid,
        used: false,
        expiresAt: Timestamp.fromMillis(Date.now() - 1000),
      });
    });
    await expectError(bob.call("joinHousehold", { code: "EXP234" }), "deadline-exceeded", /expired/);
  });

  it("removes the joiner's own empty household", async () => {
    const alice = await person("Alice");
    const bob = await person("Bob");
    await alice.call("createHousehold");
    const bobs = await bob.call<{ householdId: string }>("createHousehold");
    const { code } = await alice.call<{ code: string }>("createInvite");
    await bob.call("joinHousehold", { code });
    assert.equal(await read(`households/${bobs.householdId}`), undefined);
  });

  it("refuses to pull someone out of a shared household", async () => {
    const alice = await person("Alice");
    const bob = await person("Bob");
    const carol = await person("Carol");
    await alice.call("createHousehold");
    const { code } = await alice.call<{ code: string }>("createInvite");
    await bob.call("joinHousehold", { code });

    await carol.call("createHousehold");
    const carolsCode = await carol.call<{ code: string }>("createInvite");
    await expectError(bob.call("joinHousehold", { code: carolsCode.code }), "failed-precondition", /someone else/);
  });

  it("requires sign-in", async () => {
    const app = initializeApp({ projectId: "demo-basket", apiKey: "demo-key" }, "anon");
    apps.push(app);
    const fns = getFunctions(app, "europe-west1");
    connectFunctionsEmulator(fns, "127.0.0.1", ports.functions);
    await expectError(httpsCallable(fns, "createInvite")({}), "unauthenticated", /sign in/);
  });
});

describe("onItemWritten trigger (end to end)", () => {
  it("notifies the partner when an item is added, not the person who added it", async () => {
    const alice = await person("Alice");
    const bob = await person("Bob");
    const { householdId } = await alice.call<{ householdId: string }>("createHousehold");
    const { code } = await alice.call<{ code: string }>("createInvite");
    await bob.call("joinHousehold", { code });
    await updateDoc(doc(alice.db, `users/${alice.uid}`), { fcmTokens: ["alice-phone"] });
    await updateDoc(doc(bob.db, `users/${bob.uid}`), { fcmTokens: ["bob-phone"] });
    const lists = await getDocs(collection(alice.db, `households/${householdId}/lists`));
    await setDoc(doc(alice.db, `households/${householdId}/lists/${lists.docs[0].id}/items/i1`), {
      name: "Eggs", nameLower: "eggs", isBought: false, addedBy: alice.uid,
    });

    let outbox: Record<string, unknown>[] = [];
    for (let i = 0; i < 50 && outbox.length === 0; i++) {
      await new Promise((r) => setTimeout(r, 200));
      await env.withSecurityRulesDisabled(async (ctx) => {
        outbox = (await getDocs(collection(ctx.firestore(), "debugOutbox"))).docs.map((d) => d.data());
      });
    }
    assert.equal(outbox.length, 1);
    assert.equal(outbox[0].token, "bob-phone");
    const message = outbox[0].message as { notification: { title: string; body: string } };
    assert.equal(message.notification.title, "Groceries");
    assert.equal(message.notification.body, "Alice added Eggs");
  });
});

describe("deleteAccount", () => {
  it("deletes a lone member's household, invites and user record", async () => {
    const alice = await person("Alice");
    const { householdId } = await alice.call<{ householdId: string }>("createHousehold");
    const { code } = await alice.call<{ code: string }>("createInvite");
    await alice.call("deleteAccount");
    assert.equal(await read(`users/${alice.uid}`), undefined);
    assert.equal(await read(`households/${householdId}`), undefined);
    assert.equal(await read(`households/${householdId}/catalog/milk`), undefined);
    assert.equal(await read(`invites/${code}`), undefined);
  });

  it("leaves the household to the partner, who becomes owner", async () => {
    const alice = await person("Alice");
    const bob = await person("Bob");
    const { householdId } = await alice.call<{ householdId: string }>("createHousehold");
    const { code } = await alice.call<{ code: string }>("createInvite");
    await bob.call("joinHousehold", { code });
    await alice.call("deleteAccount");
    const h = await read(`households/${householdId}`);
    assert.deepEqual(h?.memberIds, [bob.uid]);
    assert.equal(h?.ownerId, bob.uid);
    assert.deepEqual(h?.memberNames, { [bob.uid]: "Bob" });
    assert.equal(await read(`users/${alice.uid}`), undefined);
    assert.ok(await read(`households/${householdId}/catalog/milk`), "lists and catalog stay");
  });

  it("removes the sign-in account", async () => {
    const alice = await person("Alice");
    const accounts = async () => {
      const res = await fetch(
        `http://127.0.0.1:${ports.auth}/identitytoolkit.googleapis.com/v1/projects/demo-basket/accounts:batchGet?maxResults=500`,
        { headers: { Authorization: "Bearer owner" } });
      const body = (await res.json()) as { users?: { localId: string }[] };
      return (body.users ?? []).map((u) => u.localId);
    };
    assert.ok((await accounts()).includes(alice.uid));
    await alice.call("deleteAccount");
    assert.ok(!(await accounts()).includes(alice.uid));
  });
});
