import {
  createClient,
  type SupabaseClient,
} from "npm:@supabase/supabase-js@2.95.3";

type Client = SupabaseClient<any>;

// Exposed for tests; all database and Auth operations use the service identity.
export async function handleChildLogin(
  req: Request,
  client: Client,
): Promise<Response> {
  if (req.method !== "POST") return new Response(null, { status: 405 });
  const fail = (status = 400) =>
    Response.json({ error: "Device code unavailable" }, {
      status,
      headers: { "Cache-Control": "no-store" },
    });
  let operation: string | undefined;
  try {
    const input = await req.json().catch(() => null);
    const code = input?.code;
    if (typeof code !== "string" || !/^[0-9a-f]{12}$/i.test(code)) {
      return fail();
    }
    const reserved = await client.rpc("reserve_device_code", { p_code: code })
      .maybeSingle();
    if (reserved.error) return fail(503);
    const data = reserved.data as {
      operation: string;
      student_id: string;
      profile_id: string | null;
    } | null;
    if (!data) return fail();
    operation = data.operation;
    let email: string;
    if (data.profile_id) {
      const existing = await client.auth.admin.getUserById(data.profile_id);
      if (existing.error || !existing.data.user?.email) return fail(503);
      email = existing.data.user.email;
    } else {
      email = "child-" + crypto.randomUUID() + "@madrasa.invalid";
      const created = await client.auth.admin.createUser({
        email,
        email_confirm: true,
      });
      if (created.error || !created.data.user) return fail(503);
      const bind = await client.rpc("bind_child_login", {
        p_student: data.student_id,
        p_profile: created.data.user.id,
      });
      // A network failure can leave the bind committed. Never delete this user:
      // a retry can use the stored profile, while deleting could break it.
      if (bind.error) return fail(503);
    }
    const link = await client.auth.admin.generateLink({
      type: "magiclink",
      email,
    });
    if (link.error || !link.data.properties?.hashed_token) return fail(503);
    const finished = await client.rpc("finish_device_code", {
      p_operation: operation,
    });
    if (finished.error) return fail(503);
    if (finished.data !== true) return fail();
    operation = undefined;
    return Response.json({ token_hash: link.data.properties.hashed_token }, {
      headers: { "Cache-Control": "no-store" },
    });
  } catch {
    return fail(503);
  } finally {
    if (operation) {
      try {
        await client.rpc("release_device_code", { p_operation: operation });
      } catch { /* Lease expires. */ }
    }
  }
}

if (import.meta.main) {
  const client = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );
  Deno.serve((req) => handleChildLogin(req, client));
}
