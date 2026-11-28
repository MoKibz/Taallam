import { handleToken } from "./index.ts";

const lesson = "00000000-0000-4000-8000-000000000001";
const student = "00000000-0000-4000-8000-000000000002";
const teacher = "00000000-0000-4000-8000-000000000003";
const caller = "00000000-0000-4000-8000-000000000004";
const env: Record<string, string> = {
  SUPABASE_URL: "http://backend.test",
  SUPABASE_ANON_KEY: "test-anon",
  SUPABASE_SERVICE_ROLE_KEY: "test-service",
  LIVEKIT_URL: "wss://media.test",
  LIVEKIT_ADMIN_URL: "http://media.test",
  LIVEKIT_API_KEY: "test-key",
  LIVEKIT_API_SECRET: "fictional-test-secret",
};

type Fixture = {
  role: string;
  user?: string;
  sessionVisible?: boolean;
  relationship?: boolean;
  finishOpen?: boolean;
};

async function withFixture(
  fixture: Fixture,
  run: (calls: string[]) => Promise<void>,
) {
  const saved = Object.fromEntries(
    Object.keys(env).map((key) => [key, Deno.env.get(key)]),
  );
  const originalFetch = globalThis.fetch;
  const calls: string[] = [];
  for (const [key, value] of Object.entries(env)) Deno.env.set(key, value);
  globalThis.fetch = ((input: string | URL | Request, init?: RequestInit) => {
    const url = new URL(
      typeof input === "string" || input instanceof URL ? input : input.url,
    );
    calls.push(url.pathname);
    const headers = new Headers(init?.headers);
    const user = fixture.user ?? caller;
    const response = (body: unknown, status = 200) =>
      Promise.resolve(Response.json(body, { status }));
    if (url.pathname === "/auth/v1/user") {
      if (headers.get("Authorization") !== "Bearer user-token") {
        return response({}, 401);
      }
      return response({ id: user });
    }
    if (url.pathname.startsWith("/rest/v1/rpc/")) {
      if (headers.get("Authorization") !== "Bearer test-service") {
        throw new Error("Missing service identity");
      }
      if (url.pathname.endsWith("reserve_media_open")) {
        return response("operation");
      }
      if (url.pathname.endsWith("finish_media_open")) {
        return response(fixture.finishOpen ?? true);
      }
    }
    if (url.pathname === "/twirp/livekit.RoomService/CreateRoom") {
      return response({});
    }
    if (headers.get("Authorization") !== "Bearer user-token") {
      throw new Error("RLS identity not forwarded");
    }
    switch (url.pathname) {
      case "/rest/v1/sessions":
        if (
          url.searchParams.get("id") !== `eq.${lesson}` ||
          url.searchParams.get("ended_at") !== "is.null" ||
          url.searchParams.get("mode") !== "eq.online"
        ) throw new Error("Session query lacks safety filters");
        return response(
          fixture.sessionVisible === false
            ? []
            : [{ student_id: student, teacher_id: teacher }],
        );
      case "/rest/v1/profiles":
        return response([{ role: fixture.role }]);
      case "/rest/v1/assignments":
        if (
          url.searchParams.get("teacher_id") !== `eq.${user}` ||
          url.searchParams.get("student_id") !== `eq.${student}` ||
          url.searchParams.get("ended_at") !== "is.null"
        ) throw new Error("Assignment query lacks safety filters");
        return response(
          fixture.relationship === false ? [] : [{ id: "assignment" }],
        );
      case "/rest/v1/students":
        if (
          url.searchParams.get("profile_id") !== `eq.${user}` ||
          url.searchParams.get("id") !== `eq.${student}`
        ) throw new Error("Student query lacks safety filters");
        return response(
          fixture.relationship === false ? [] : [{ id: student }],
        );
      case "/rest/v1/guardians":
        if (
          url.searchParams.get("parent_id") !== `eq.${user}` ||
          url.searchParams.get("student_id") !== `eq.${student}` ||
          url.searchParams.get("consent_at") !== "not.is.null"
        ) throw new Error("Guardian query lacks consent filter");
        return response(
          fixture.relationship === false ? [] : [{ student_id: student }],
        );
      default:
        throw new Error(`Unexpected request ${url.pathname}`);
    }
  }) as typeof fetch;
  try {
    await run(calls);
  } finally {
    globalThis.fetch = originalFetch;
    for (const [key, value] of Object.entries(saved)) {
      if (value === undefined) Deno.env.delete(key);
      else Deno.env.set(key, value);
    }
  }
}

const request = (body: unknown = { session_id: lesson }) =>
  new Request("http://function.test", {
    method: "POST",
    headers: {
      Authorization: "Bearer user-token",
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });

for (
  const [role, user] of [["teacher", teacher], ["student", caller], [
    "parent",
    caller,
  ]] as const
) {
  Deno.test(`authorized ${role} receives a room token`, async () => {
    await withFixture({ role, user }, async (calls) => {
      const result = await handleToken(request());
      if (
        result.status !== 200 || !(await result.json()).token ||
        !calls.includes("/rest/v1/rpc/finish_media_open")
      ) throw new Error(`Failed to issue ${role} token: ${result.status}`);
    });
  });
}

for (
  const [name, fixture] of [
    ["other teacher", { role: "teacher" }],
    ["unassigned teacher", {
      role: "teacher",
      user: teacher,
      relationship: false,
    }],
    ["other student", { role: "student", relationship: false }],
    ["unconsenting or unrelated parent", {
      role: "parent",
      relationship: false,
    }],
    ["admin", { role: "admin" }],
    ["unavailable lesson", { role: "student", sessionVisible: false }],
  ] as const
) {
  Deno.test(`refuses ${name} before opening a room`, async () => {
    await withFixture(fixture, async (calls) => {
      const result = await handleToken(request());
      if (
        result.status !== 403 ||
        calls.includes("/rest/v1/rpc/reserve_media_open")
      ) throw new Error(`Unexpected access for ${name}`);
    });
  });
}

Deno.test("refuses a token when a lesson ends while its room opens", async () => {
  await withFixture({ role: "student", finishOpen: false }, async (calls) => {
    const result = await handleToken(request());
    if (
      result.status !== 403 ||
      !calls.includes("/twirp/livekit.RoomService/CreateRoom")
    ) throw new Error("Closing lesson issued a token");
  });
});

Deno.test("rejects malformed lesson identifiers without backend access", async () => {
  await withFixture({ role: "student" }, async (calls) => {
    const result = await handleToken(request({ session_id: "not-a-uuid" }));
    if (result.status !== 400 || calls.length !== 0) {
      throw new Error("Malformed identifier reached backend");
    }
  });
});
