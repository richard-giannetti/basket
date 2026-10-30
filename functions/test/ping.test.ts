import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { ports } from "./ports.js";

// Calls the deployed-to-emulator `ping` callable over HTTP.
describe("ping callable", () => {
  it("answers ok from the Functions emulator", async () => {
    const res = await fetch(
      `http://127.0.0.1:${ports.functions}/demo-basket/europe-west1/ping`,
      { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ data: {} }) },
    );
    assert.equal(res.status, 200);
    const body = (await res.json()) as { result: { ok: boolean } };
    assert.equal(body.result.ok, true);
  });
});
