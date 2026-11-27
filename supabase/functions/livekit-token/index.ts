// Supabase validates the bearer with GoTrue. Every subsequent lookup uses that
// same user's RLS context. The client supplies only a lesson UUID.
const json = (data: unknown, status = 200) =>
  Response.json(data, { status, headers: { "Cache-Control": "no-store" } });
const encoder = new TextEncoder();
const uuid = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;
type Role = "teacher" | "student" | "parent";

function base64url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll(
    "/",
    "_",
  ).replace(/=+$/, "");
}

export async function signRoomToken(
  key: string,
  secret: string,
  user: string,
  session: string,
  role: Role,
) {
  const now = Math.floor(Date.now() / 1000);
  const sources = role === "teacher"
    ? ["microphone", "camera"]
    : role === "student"
    ? ["microphone"]
    : [];
  const claims = {
    iss: key,
    sub: user,
    nbf: now - 5,
    exp: now + 600,
    metadata: role,
    video: {
      room: "lesson-" + session,
      roomJoin: true,
      canSubscribe: true,
      canPublish: role !== "parent",
      canPublishSources: sources,
      canPublishData: false,
      canUpdateOwnMetadata: false,
    },
  };
  const body = [{ alg: "HS256", typ: "JWT" }, claims]
    .map((value) => base64url(encoder.encode(JSON.stringify(value)))).join(".");
  const signingKey = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    signingKey,
    encoder.encode(body),
  );
  return body + "." + base64url(new Uint8Array(signature));
}

export async function handleToken(request: Request): Promise<Response> {
  if (request.method !== "POST") return json({ error: "POST required" }, 405);
  const bearer = request.headers.get("Authorization");
  if (!bearer?.startsWith("Bearer ")) {
    return json({ error: "Sign in required" }, 401);
  }
  const input = await request.json().catch(() => null);
  const id = input?.session_id;
  if (typeof id !== "string" || !uuid.test(id)) {
    return json({ error: "Invalid session" }, 400);
  }
  const backend = Deno.env.get("SUPABASE_URL");
  const apiKey = Deno.env.get("SUPABASE_ANON_KEY");
  const mediaUrl = Deno.env.get("LIVEKIT_URL");
  const mediaKey = Deno.env.get("LIVEKIT_API_KEY");
  const mediaSecret = Deno.env.get("LIVEKIT_API_SECRET");
  if (!backend || !apiKey || !mediaUrl || !mediaKey || !mediaSecret) {
    return json({ error: "Call service unavailable" }, 503);
  }
  const headers = { Authorization: bearer, apikey: apiKey };
  const denied = () => json({ error: "Lesson unavailable" }, 403);
  try {
    const auth = await fetch(backend + "/auth/v1/user", { headers });
    if (!auth.ok) return json({ error: "Sign in required" }, 401);
    const { id: user } = await auth.json();
    async function rows(table: string, query: Record<string, string>) {
      const response = await fetch(
        backend + "/rest/v1/" + table + "?" + new URLSearchParams(query),
        { headers },
      );
      if (!response.ok) throw new Error("Lookup failed");
      return await response.json();
    }
    const [sessions, profiles] = await Promise.all([
      rows("sessions", {
        select: "student_id,teacher_id",
        id: "eq." + id,
        mode: "eq.online",
        ended_at: "is.null",
      }),
      rows("profiles", { select: "role", id: "eq." + user }),
    ]);
    if (sessions.length !== 1 || profiles.length !== 1) return denied();
    const session = sessions[0];
    const role = profiles[0].role;
    if (role === "teacher") {
      if (
        session.teacher_id !== user ||
        !(await rows("assignments", {
          select: "id",
          student_id: "eq." + session.student_id,
          teacher_id: "eq." + user,
          ended_at: "is.null",
        })).length
      ) return denied();
    } else if (role === "student") {
      if (
        !(await rows("students", {
          select: "id",
          id: "eq." + session.student_id,
          profile_id: "eq." + user,
        })).length
      ) return denied();
    } else if (role === "parent") {
      if (
        !(await rows("guardians", {
          select: "student_id",
          student_id: "eq." + session.student_id,
          parent_id: "eq." + user,
          consent_at: "not.is.null",
        })).length
      ) return denied();
    } else return denied();
    return json({
      url: mediaUrl,
      token: await signRoomToken(mediaKey, mediaSecret, user, id, role),
    });
  } catch {
    return json({ error: "Call service unavailable" }, 503);
  }
}

if (import.meta.main) Deno.serve(handleToken);
