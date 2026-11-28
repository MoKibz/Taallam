// Server-only clients. The participant token endpoint never returns these grants.
const utf8 = new TextEncoder();

function base64url(bytes: Uint8Array) {
  return btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll(
    "/",
    "_",
  ).replaceAll("=", "");
}

export async function signClaims(claims: object, secret: string) {
  const body = [{ alg: "HS256", typ: "JWT" }, claims]
    .map((v) => base64url(utf8.encode(JSON.stringify(v)))).join(".");
  const key = await crypto.subtle.importKey(
    "raw",
    utf8.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign("HMAC", key, utf8.encode(body));
  return body + "." + base64url(new Uint8Array(signature));
}

export async function roomCommand(
  action: "CreateRoom" | "DeleteRoom",
  session: string,
) {
  const url = Deno.env.get("LIVEKIT_ADMIN_URL");
  const key = Deno.env.get("LIVEKIT_API_KEY");
  const secret = Deno.env.get("LIVEKIT_API_SECRET");
  if (!url || !key || !secret) throw new Error("Media control unavailable");
  const now = Math.floor(Date.now() / 1000);
  const jwt = await signClaims({
    iss: key,
    nbf: now - 5,
    exp: now + 30,
    video: { roomCreate: true },
  }, secret);
  const name = "lesson-" + session;
  const res = await fetch(url + "/twirp/livekit.RoomService/" + action, {
    method: "POST",
    signal: AbortSignal.timeout(3500),
    redirect: "error",
    headers: {
      Authorization: "Bearer " + jwt,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(action === "CreateRoom" ? { name } : { room: name }),
  });
  if (res.ok) {
    await res.body?.cancel();
    return;
  }
  const reason = await res.json().catch(() => null);
  if (
    action === "DeleteRoom" && res.status === 404 &&
    reason?.code === "not_found"
  ) return;
  throw new Error("Media control unavailable");
}

async function serviceRpc<T>(name: string, params: object): Promise<T> {
  const backend = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!backend || !key) throw new Error("Database unavailable");
  const res = await fetch(backend + "/rest/v1/rpc/" + name, {
    method: "POST",
    signal: AbortSignal.timeout(4000),
    redirect: "error",
    headers: {
      Authorization: "Bearer " + key,
      apikey: key,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(params),
  });
  if (!res.ok) {
    await res.body?.cancel();
    throw new Error("Media state unavailable");
  }
  const text = await res.text();
  return (text ? JSON.parse(text) : null) as T;
}

// The DB locks the session when reserving each attempt. Issuance waits for the
// second check so an end or withdrawal during a CreateRoom cannot mint a token.
export async function openLessonRoom(session: string) {
  const operation = await serviceRpc<string | null>("reserve_media_open", {
    p_session: session,
  });
  if (!operation) return false;
  // An uncertain response retains its short-lived lease. A closing worker will
  // wait out a delayed server operation instead of racing the in-flight create.
  await roomCommand("CreateRoom", session);
  return await serviceRpc<boolean>("finish_media_open", {
    p_session: session,
    p_operation: operation,
  });
}

export async function closePendingRooms(session: string | null = null) {
  const rows = await serviceRpc<{ session_id: string }[]>(
    "claim_media_closures",
    { p_session: session },
  );
  await Promise.all(rows.map(async ({ session_id }) => {
    await roomCommand("DeleteRoom", session_id);
    await serviceRpc("ack_media_close", { p_session: session_id });
  }));
}
