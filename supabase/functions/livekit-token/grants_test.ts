import { signRoomToken } from "./index.ts";

for (
  const [role, sources] of [
    ["teacher", ["microphone", "camera"]],
    ["student", ["microphone"]],
    ["parent", []],
  ] as const
) {
  Deno.test(role + " token has only the permitted media grants", async () => {
    const secret = "fictional-test-signing-secret";
    const token = await signRoomToken(
      "test",
      secret,
      "account",
      "session",
      role,
    );
    const [header, payload, signature] = token.split(".");
    const decode = (part: string) =>
      Uint8Array.from(
        atob(part.replaceAll("-", "+").replaceAll("_", "/")),
        (c) => c.charCodeAt(0),
      );
    const key = await crypto.subtle.importKey(
      "raw",
      new TextEncoder().encode(secret),
      { name: "HMAC", hash: "SHA-256" },
      false,
      ["verify"],
    );
    const valid = await crypto.subtle.verify(
      "HMAC",
      key,
      decode(signature),
      new TextEncoder().encode(header + "." + payload),
    );
    const claims = JSON.parse(new TextDecoder().decode(decode(payload)));
    const grant = claims.video;
    if (
      !valid || claims.iss !== "test" || claims.sub !== "account" ||
      claims.metadata !== role ||
      claims.exp <= Date.now() / 1000 || claims.exp - claims.nbf > 610 ||
      grant.room !== "lesson-session" || grant.roomJoin !== true ||
      grant.canSubscribe !== true ||
      grant.canPublishData !== false || grant.canUpdateOwnMetadata !== false ||
      grant.canPublish !== (role !== "parent") ||
      JSON.stringify(grant.canPublishSources) !== JSON.stringify(sources)
    ) {
      throw new Error("Unexpected room token claims");
    }
  });
}
