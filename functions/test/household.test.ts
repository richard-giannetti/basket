import { after, before, beforeEach, describe, it } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { initializeTestEnvironment, type RulesTestEnvironment } from "@firebase/rules-unit-testing";
import { deleteApp, initializeApp, type FirebaseApp } from "firebase/app";
import { connectAuthEmulator, getAuth, signInAnonymously } from "firebase/auth";
import { connectFirestoreEmulator, doc, getDoc, getFirestore, setDoc, Timestamp } from "firebase/firestore";
import { connectFunctionsEmulator, getFunctions, httpsCallable } from "firebase/functions";

// Talks to the Auth, Firestore and Functions emulators exactly like the iOS app does.
let env: RulesTestEnvironment;
const apps: FirebaseApp[] = [];

interface Person {
  uid: string;
  call: <T = Record<string, unknown>>(name: string, data?: unknown) => Promise<T>;
}

async function person(name: string): Promise<Person> {
  const app = initializeApp({ projectId: "demo-basket", apiKey: "demo-key" }, `${name}-${Math.random()}`);
  apps.push(app);
  const auth = getAuth(app);
  connectAuthEmulator(auth, "http://127.0.0.1:9099", { disableWarnings: true });
  const db = getFirestore(app);
  connectFirestoreEmulator(db, "127.0.0.1", 8080);
  const fns = getFunctions(app, "europe-west1");
  connectFunctionsEmulator(fns, "127.0.0.1", 5001);
  const { user } = await signInAnonymously(auth);
  await setDoc(doc(db, `users/${user.uid}`), { displayName: name, householdId: null });
  return {
    uid: user.uid,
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
    firestore: { rules: readFileSync("../firestore.rules", "utf8"), host: "127.0.0.1", port: 8080 },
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
    connectFunctionsEmulator(fns, "127.0.0.1", 5001);
    await expectError(httpsCallable(fns, "createInvite")({}), "unauthenticated", /sign in/);
  });
});
