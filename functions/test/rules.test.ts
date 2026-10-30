import { after, before, beforeEach, describe, it } from "node:test";
import { readFileSync } from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import { doc, getDoc, setDoc, updateDoc, deleteDoc } from "firebase/firestore";

let env: RulesTestEnvironment;

const household = {
  name: "Home",
  ownerId: "alice",
  memberIds: ["alice", "bob"],
  memberNames: { alice: "Alice", bob: "Bob" },
};

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-basket",
    firestore: { rules: readFileSync("../firestore.rules", "utf8") },
  });
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/alice"), { displayName: "Alice", householdId: "h1" });
    await setDoc(doc(db, "households/h1"), household);
    await setDoc(doc(db, "households/h1/lists/l1"), { name: "Groceries" });
    await setDoc(doc(db, "invites/ABC234"), { householdId: "h1", used: false });
  });
});

const as = (uid: string) => env.authenticatedContext(uid).firestore();

describe("users", () => {
  it("lets me read my own user doc", async () => {
    await assertSucceeds(getDoc(doc(as("alice"), "users/alice")));
  });

  it("blocks reading someone else's user doc", async () => {
    await assertFails(getDoc(doc(as("bob"), "users/alice")));
  });

  it("blocks signed-out reads", async () => {
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), "users/alice")));
  });

  it("lets me create my user doc without a household", async () => {
    await assertSucceeds(setDoc(doc(as("carol"), "users/carol"), { displayName: "Carol", householdId: null }));
  });

  it("blocks creating my user doc already pointing at a household", async () => {
    await assertFails(setDoc(doc(as("carol"), "users/carol"), { displayName: "Carol", householdId: "h1" }));
  });

  it("blocks an empty display name", async () => {
    await assertFails(setDoc(doc(as("carol"), "users/carol"), { displayName: "", householdId: null }));
  });

  it("lets me change my name but not my household", async () => {
    await assertSucceeds(updateDoc(doc(as("alice"), "users/alice"), { displayName: "Ali" }));
    await assertFails(updateDoc(doc(as("alice"), "users/alice"), { householdId: "h2" }));
  });

  it("blocks deleting a user doc directly", async () => {
    await assertFails(deleteDoc(doc(as("alice"), "users/alice")));
  });
});

describe("households", () => {
  it("lets members read the household", async () => {
    await assertSucceeds(getDoc(doc(as("alice"), "households/h1")));
    await assertSucceeds(getDoc(doc(as("bob"), "households/h1")));
  });

  it("blocks strangers", async () => {
    await assertFails(getDoc(doc(as("mallory"), "households/h1")));
  });

  it("blocks creating a household from the app", async () => {
    await assertFails(setDoc(doc(as("carol"), "households/h2"), { ...household, ownerId: "carol", memberIds: ["carol"] }));
  });

  it("blocks changing memberIds from the app", async () => {
    await assertFails(updateDoc(doc(as("alice"), "households/h1"), { memberIds: ["alice", "bob", "mallory"] }));
  });

  it("blocks changing the owner", async () => {
    await assertFails(updateDoc(doc(as("bob"), "households/h1"), { ownerId: "bob" }));
  });

  it("lets a member rename the household and their own name", async () => {
    await assertSucceeds(updateDoc(doc(as("bob"), "households/h1"), { name: "Casa", "memberNames.bob": "Bobby" }));
  });

  it("blocks changing the partner's name", async () => {
    await assertFails(updateDoc(doc(as("bob"), "households/h1"), { "memberNames.alice": "Nope" }));
  });

  it("blocks deleting the household from the app", async () => {
    await assertFails(deleteDoc(doc(as("alice"), "households/h1")));
  });
});

describe("household subcollections", () => {
  it("lets members read and write lists", async () => {
    await assertSucceeds(getDoc(doc(as("bob"), "households/h1/lists/l1")));
    await assertSucceeds(setDoc(doc(as("bob"), "households/h1/lists/l2"), { name: "Pharmacy" }));
    await assertSucceeds(setDoc(doc(as("alice"), "households/h1/lists/l1/items/i1"), { name: "Milk" }));
  });

  it("blocks strangers from lists and items", async () => {
    await assertFails(getDoc(doc(as("mallory"), "households/h1/lists/l1")));
    await assertFails(setDoc(doc(as("mallory"), "households/h1/lists/l1/items/i1"), { name: "Spam" }));
  });
});

describe("invites", () => {
  it("are never readable or writable from the app", async () => {
    await assertFails(getDoc(doc(as("alice"), "invites/ABC234")));
    await assertFails(setDoc(doc(as("alice"), "invites/ZZZ999"), { householdId: "h1" }));
  });
});
