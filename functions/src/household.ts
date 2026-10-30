import { getAuth } from "firebase-admin/auth";
import { getFirestore, FieldValue, Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall, type CallableRequest } from "firebase-functions/v2/https";
import { CATALOG, CATALOG_VERSION, CATEGORIES, DEFAULT_LIST } from "./catalogSeed.js";
import {
  generateInviteCode,
  INVITE_TTL_MS,
  MAX_MEMBERS,
  normalizeInviteCode,
} from "./inviteCode.js";

const db = () => getFirestore();

function requireUid(req: CallableRequest): string {
  if (!req.auth) throw new HttpsError("unauthenticated", "Please sign in first.");
  return req.auth.uid;
}

interface UserDoc {
  displayName?: string;
  householdId?: string | null;
}

interface HouseholdDoc {
  ownerId: string;
  memberIds: string[];
}

/**
 * Creates a household with the caller as owner and only member.
 * Idempotent: if the caller already has a household, returns it.
 */
export const createHousehold = onCall(async (req) => {
  const uid = requireUid(req);
  const rawName = typeof req.data?.name === "string" ? req.data.name.trim() : "";
  const name = rawName.slice(0, 40) || "Home";

  return db().runTransaction(async (tx) => {
    const userRef = db().doc(`users/${uid}`);
    const user = await tx.get(userRef);
    if (!user.exists) throw new HttpsError("failed-precondition", "Please choose your name first.");
    const userData = user.data() as UserDoc;

    if (userData.householdId) {
      const existing = await tx.get(db().doc(`households/${userData.householdId}`));
      if (existing.exists) return { householdId: existing.id };
    }

    const householdRef = db().collection("households").doc();
    tx.set(householdRef, {
      name,
      ownerId: uid,
      memberIds: [uid],
      memberNames: { [uid]: userData.displayName ?? "" },
      catalogVersion: CATALOG_VERSION,
      createdAt: FieldValue.serverTimestamp(),
    });
    for (const c of CATEGORIES) tx.set(householdRef.collection("categories").doc(c.id), { ...c, hidden: false });
    for (const item of CATALOG) {
      const { id, ...data } = item;
      tx.set(householdRef.collection("catalog").doc(id), { ...data, hidden: false, purchaseCount: 0 });
    }
    tx.set(householdRef.collection("lists").doc(), {
      ...DEFAULT_LIST,
      createdBy: uid,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
    tx.update(userRef, { householdId: householdRef.id });
    return { householdId: householdRef.id };
  });
});

/** Makes a 6-character code, valid for 24 h or one use, for the caller's household. */
export const createInvite = onCall(async (req) => {
  const uid = requireUid(req);
  const user = await db().doc(`users/${uid}`).get();
  const householdId = (user.data() as UserDoc | undefined)?.householdId;
  if (!householdId) throw new HttpsError("failed-precondition", "Create a household first.");

  const household = await db().doc(`households/${householdId}`).get();
  const data = household.data() as HouseholdDoc | undefined;
  if (!data || !data.memberIds.includes(uid)) {
    throw new HttpsError("permission-denied", "You're not in this household.");
  }
  if (data.memberIds.length >= MAX_MEMBERS) {
    throw new HttpsError("failed-precondition", "Your household already has two people.");
  }

  const expiresAt = Timestamp.fromMillis(Date.now() + INVITE_TTL_MS);
  for (let attempt = 0; attempt < 5; attempt++) {
    const code = generateInviteCode();
    try {
      // create() fails if the code is already taken, so codes stay unique.
      await db().doc(`invites/${code}`).create({
        householdId,
        createdBy: uid,
        createdAt: FieldValue.serverTimestamp(),
        expiresAt,
        used: false,
      });
      return { code, expiresAt: expiresAt.toDate().toISOString() };
    } catch (err) {
      if ((err as { code?: number }).code !== 6) throw err; // 6 = ALREADY_EXISTS
    }
  }
  throw new HttpsError("internal", "Couldn't make a code. Please try again.");
});

/**
 * Adds the caller to the household behind `code`. Checks the code exists, is unused and
 * unexpired, and that the household has room. If the caller is alone in a household of their
 * own, that empty household is removed so they can join their partner's.
 */
export const joinHousehold = onCall(async (req) => {
  const uid = requireUid(req);
  const code = normalizeInviteCode(req.data?.code);
  if (!code) throw new HttpsError("invalid-argument", "Codes are 6 letters and numbers. Check it and try again.");

  const result = await db().runTransaction(async (tx) => {
    const inviteRef = db().doc(`invites/${code}`);
    const userRef = db().doc(`users/${uid}`);
    const [invite, user] = await Promise.all([tx.get(inviteRef), tx.get(userRef)]);

    if (!user.exists) throw new HttpsError("failed-precondition", "Please choose your name first.");
    if (!invite.exists) throw new HttpsError("not-found", "That code doesn't exist. Check it and try again.");

    const inviteData = invite.data() as { householdId: string; used: boolean; expiresAt: Timestamp; usedBy?: string };
    const householdRef = db().doc(`households/${inviteData.householdId}`);
    const household = await tx.get(householdRef);
    const householdData = household.data() as HouseholdDoc | undefined;
    if (!householdData) throw new HttpsError("not-found", "That household no longer exists.");

    // Already a member (e.g. a retry after a dropped connection): nothing to do.
    if (householdData.memberIds.includes(uid)) return { householdId: household.id, oldHouseholdId: null };

    if (inviteData.used) throw new HttpsError("failed-precondition", "That code has already been used. Ask for a new one.");
    if (inviteData.expiresAt.toMillis() < Date.now()) {
      throw new HttpsError("deadline-exceeded", "That code has expired. Ask for a new one.");
    }
    if (householdData.memberIds.length >= MAX_MEMBERS) {
      throw new HttpsError("resource-exhausted", "This household is already full.");
    }

    const userData = user.data() as UserDoc;
    let oldHouseholdId: string | null = null;
    if (userData.householdId && userData.householdId !== household.id) {
      const old = await tx.get(db().doc(`households/${userData.householdId}`));
      const oldData = old.data() as HouseholdDoc | undefined;
      if (oldData && oldData.memberIds.some((m) => m !== uid)) {
        throw new HttpsError("failed-precondition", "You're already in a household with someone else.");
      }
      if (oldData) oldHouseholdId = old.id;
    }

    tx.update(householdRef, {
      memberIds: FieldValue.arrayUnion(uid),
      [`memberNames.${uid}`]: userData.displayName ?? "",
    });
    tx.update(inviteRef, { used: true, usedBy: uid, usedAt: FieldValue.serverTimestamp() });
    tx.update(userRef, { householdId: household.id });
    return { householdId: household.id, oldHouseholdId };
  });

  if (result.oldHouseholdId) {
    await db().recursiveDelete(db().doc(`households/${result.oldHouseholdId}`));
  }
  return { householdId: result.householdId };
});

/**
 * Adds any starter categories/catalog items a household is missing (households created before
 * the catalog existed, or after CATALOG_VERSION is bumped). Never overwrites the household's edits.
 */
export const ensureCatalog = onCall(async (req) => {
  const uid = requireUid(req);
  const user = await db().doc(`users/${uid}`).get();
  const householdId = (user.data() as UserDoc | undefined)?.householdId;
  if (!householdId) throw new HttpsError("failed-precondition", "Create a household first.");
  const householdRef = db().doc(`households/${householdId}`);
  const household = await householdRef.get();
  const data = household.data() as (HouseholdDoc & { catalogVersion?: number }) | undefined;
  if (!data || !data.memberIds.includes(uid)) throw new HttpsError("permission-denied", "You're not in this household.");
  if ((data.catalogVersion ?? 0) >= CATALOG_VERSION) return { added: 0 };

  const [cats, items] = await Promise.all([
    householdRef.collection("categories").listDocuments(),
    householdRef.collection("catalog").listDocuments(),
  ]);
  const haveCats = new Set(cats.map((d) => d.id));
  const haveItems = new Set(items.map((d) => d.id));
  const batch = db().batch();
  let added = 0;
  for (const c of CATEGORIES) {
    if (!haveCats.has(c.id)) { batch.set(householdRef.collection("categories").doc(c.id), { ...c, hidden: false }); added++; }
  }
  for (const item of CATALOG) {
    if (haveItems.has(item.id)) continue;
    const { id, ...rest } = item;
    batch.set(householdRef.collection("catalog").doc(id), { ...rest, hidden: false, purchaseCount: 0 });
    added++;
  }
  batch.update(householdRef, { catalogVersion: CATALOG_VERSION });
  await batch.commit();
  return { added };
});

/**
 * US-12: removes the caller's user record, membership and sign-in. If they were the last
 * member, the household (lists, items, catalog) and its invites are deleted too; otherwise
 * the partner keeps everything and becomes owner.
 */
export const deleteAccount = onCall(async (req) => {
  const uid = requireUid(req);
  const userRef = db().doc(`users/${uid}`);
  const householdId = (await userRef.get()).get("householdId") as string | undefined;

  if (householdId) {
    const householdRef = db().doc(`households/${householdId}`);
    const lastMember = await db().runTransaction(async (tx) => {
      const household = await tx.get(householdRef);
      if (!household.exists) return false;
      const remaining = ((household.get("memberIds") as string[]) ?? []).filter((m) => m !== uid);
      if (remaining.length === 0) return true;
      const ownerId = household.get("ownerId") === uid ? remaining[0] : household.get("ownerId");
      tx.update(householdRef, {
        memberIds: remaining,
        ownerId,
        [`memberNames.${uid}`]: FieldValue.delete(),
      });
      return false;
    });
    if (lastMember) {
      await db().recursiveDelete(householdRef);
      const invites = await db().collection("invites").where("householdId", "==", householdId).get();
      await Promise.all(invites.docs.map((d) => d.ref.delete()));
    }
  }

  await userRef.delete();
  try {
    await getAuth().deleteUser(uid);
  } catch (err) {
    if ((err as { code?: string }).code !== "auth/user-not-found") throw err;
  }
  return { deleted: true };
});
