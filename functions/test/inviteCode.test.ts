import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { generateInviteCode, INVITE_ALPHABET, normalizeInviteCode } from "../src/inviteCode.js";

describe("invite codes", () => {
  it("are 6 characters from the safe alphabet", () => {
    for (let i = 0; i < 200; i++) {
      const code = generateInviteCode();
      assert.equal(code.length, 6);
      for (const ch of code) assert.ok(INVITE_ALPHABET.includes(ch), ch);
    }
  });

  it("never contain 0, O, 1 or I", () => {
    for (const ch of "0O1I") assert.ok(!INVITE_ALPHABET.includes(ch));
  });

  it("normalize lowercase and spaces", () => {
    assert.equal(normalizeInviteCode(" abc 234 "), "ABC234");
    assert.equal(normalizeInviteCode("abc-234"), "ABC234");
  });

  it("reject wrong length or confusing characters", () => {
    assert.equal(normalizeInviteCode("ABC23"), null);
    assert.equal(normalizeInviteCode("ABC2340"), null);
    assert.equal(normalizeInviteCode("ABCD10"), null);
    assert.equal(normalizeInviteCode(42), null);
  });
});
