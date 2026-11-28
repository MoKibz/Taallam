import { connect } from "node:http2";
import { createPrivateKey, sign } from "node:crypto";
import { readFileSync } from "node:fs";
import { setTimeout as sleep } from "node:timers/promises";
import { pathToFileURL } from "node:url";

export function providerToken(key, keyId, team, now) {
  const encode = (value) =>
    Buffer.from(JSON.stringify(value)).toString("base64url");
  const content = encode({ alg: "ES256", kid: keyId }) + "." +
    encode({ iss: team, iat: now });
  const signature = sign("SHA256", Buffer.from(content), {
    key,
    dsaEncoding: "ieee-p1363",
  });
  return content + "." + signature.toString("base64url");
}

export function callRequest(job, authorization, topic) {
  return {
    ":method": "POST",
    ":path": "/3/device/" + job.device_token,
    authorization: "bearer " + authorization,
    "apns-topic": topic,
    "apns-push-type": "alert",
    "apns-priority": "10",
    "apns-expiration": "0",
    "apns-collapse-id": job.session_id,
  };
}

// Never include the pupil, teacher, account ID or lesson content on a lock screen.
const payload = JSON.stringify({
  aps: { alert: { "loc-key": "lessonIncoming" }, sound: "default" },
});

function openSender() {
  const connections = new Map();
  return async (environment, headers) => {
    const host = environment === "development"
      ? "api.sandbox.push.apple.com"
      : "api.push.apple.com";
    let client = connections.get(host);
    if (!client || client.closed || client.destroyed) {
      client = connect("https://" + host);
      connections.set(host, client);
      client.on("error", () => client.destroy());
      client.on("goaway", () => client.close());
    }
    return await new Promise((resolve, reject) => {
      const stream = client.request(headers);
      let status, body = "";
      const timeout = setTimeout(
        () => stream.destroy(new Error("APNs timeout")),
        4000,
      );
      stream.on("close", () => clearTimeout(timeout));
      stream.on("error", reject);
      stream.on("aborted", () => reject(new Error("APNs unavailable")));
      stream.on("response", (h) => {
        status = h[":status"];
      });
      stream.setEncoding("utf8");
      stream.on("data", (data) => {
        body += data;
      });
      stream.on("end", () => {
        try {
          resolve({ status, reason: body && JSON.parse(body).reason });
        } catch {
          reject(new Error("Unreadable APNs response"));
        }
      });
      stream.end(payload);
    });
  };
}

export async function deliver(job, sender, rpc, jwt, topic) {
  const result = await sender(
    job.push_environment,
    callRequest(job, jwt, topic),
  );
  const invalid = result.status === 410 ||
    (result.status === 400 && result.reason === "BadDeviceToken");
  if (invalid || result.status === 200) {
    await rpc("finish_call_alert", {
      p_claim: job.claim_id,
      p_invalid: invalid,
    });
  } else {
    throw new Error("Apple push refused: " + result.status);
  }
}

async function run() {
  const {
    APNS_KEY_ID: keyId,
    APNS_TEAM_ID: team,
    APNS_TOPIC: topic,
    SERVICE_ROLE_KEY: service,
  } = process.env;
  if (!keyId || !team || !topic || !service) {
    throw new Error("Missing call alert settings");
  }
  const key = createPrivateKey(readFileSync("/run/secrets/madrasa-apns.p8"));
  const sender = openSender();
  async function rpc(name, params) {
    const response = await fetch("http://api-gw:8000/rest/v1/rpc/" + name, {
      method: "POST",
      headers: {
        authorization: "Bearer " + service,
        apikey: service,
        "content-type": "application/json",
      },
      body: JSON.stringify(params),
      signal: AbortSignal.timeout(3500),
    });
    if (!response.ok) {
      throw new Error("Notification database " + response.status);
    }
    return response.status === 204 ? null : response.json();
  }
  let jwt, issued = 0;
  while (true) {
    try {
      const jobs = await rpc("claim_call_alerts", {});
      if (jobs.length) {
        const now = Math.floor(Date.now() / 1000);
        if (!jwt || now - issued >= 3000) {
          jwt = providerToken(key, keyId, team, now);
          issued = now;
        }
        const results = await Promise.allSettled(
          jobs.map((job) => deliver(job, sender, rpc, jwt, topic)),
        );
        if (results.some((item) => item.status === "rejected")) {
          console.error("Call alert delivery deferred");
        }
      }
    } catch {
      console.error("Call alert worker unavailable");
    }
    await sleep(2000);
  }
}
if (
  process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href
) await run();
