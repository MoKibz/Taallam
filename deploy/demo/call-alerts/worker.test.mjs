import test from "node:test";
import assert from "node:assert/strict";
import { generateKeyPairSync, verify } from "node:crypto";
import { deliver, providerToken } from "./worker.mjs";

test("Apple token has a valid P-256 JOSE signature", () => {
  const { privateKey, publicKey } = generateKeyPairSync("ec", {
    namedCurve: "P-256",
  });
  const [h, p, s] = providerToken(privateKey, "key", "team", 1700000000).split(
    ".",
  );
  assert.deepEqual(JSON.parse(Buffer.from(h, "base64url")), {
    alg: "ES256",
    kid: "key",
  });
  assert.deepEqual(JSON.parse(Buffer.from(p, "base64url")), {
    iss: "team",
    iat: 1700000000,
  });
  assert(
    verify("SHA256", Buffer.from(h + "." + p), {
      key: publicKey,
      dsaEncoding: "ieee-p1363",
    }, Buffer.from(s, "base64url")),
  );
});
test("delivery expires immediately, deduplicates and retries temporary failures", async () => {
  const job = {
    device_token: "a".repeat(64),
    session_id: "lesson",
    push_environment: "development",
    claim_id: "claim",
  };
  for (
    const [status, reason, invalid] of [
      [200, "", false],
      [410, "Unregistered", true],
      [400, "BadDeviceToken", true],
      [429, "TooManyRequests", null],
    ]
  ) {
    const writes = [];
    const send = async (env, h) => {
      assert.equal(env, "development");
      assert.equal(h["apns-push-type"], "alert");
      assert.equal(h["apns-expiration"], "0");
      assert.equal(h["apns-collapse-id"], "lesson");
      assert.equal(h[":path"], "/3/device/" + job.device_token);
      return { status, reason };
    };
    const result = deliver(
      job,
      send,
      async (...args) => writes.push(args),
      "jwt",
      "topic",
    );
    if (invalid === null) {
      await assert.rejects(result);
      assert.deepEqual(writes, []);
    } else {
      await result;
      assert.deepEqual(writes, [["finish_call_alert", {
        p_claim: "claim",
        p_invalid: invalid,
      }]]);
    }
  }
});
