import { randomInt } from "node:crypto";

/** Letters and digits that are hard to confuse: no 0/O/1/I (docs/05-architecture.md). */
export const INVITE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
export const INVITE_LENGTH = 6;
export const INVITE_TTL_MS = 24 * 60 * 60 * 1000;
export const MAX_MEMBERS = 2;

export function generateInviteCode(nextIndex: (max: number) => number = randomInt): string {
  let code = "";
  for (let i = 0; i < INVITE_LENGTH; i++) {
    code += INVITE_ALPHABET[nextIndex(INVITE_ALPHABET.length)];
  }
  return code;
}

/** Uppercases, strips spaces/dashes; returns null when it can't be a valid code. */
export function normalizeInviteCode(raw: unknown): string | null {
  if (typeof raw !== "string") return null;
  const code = raw.toUpperCase().replace(/[\s-]/g, "");
  if (code.length !== INVITE_LENGTH) return null;
  for (const ch of code) {
    if (!INVITE_ALPHABET.includes(ch)) return null;
  }
  return code;
}
