import { closePendingRooms } from "../_shared/media_rooms.ts";
// Forward the caller's authenticated token. The RPC validates ownership and
// commits the entire wrap-up under the session row lock.
Deno.serve(async (request: Request) => {
  if (request.method !== "POST") return new Response(null, { status: 405 });
  const authorization = request.headers.get("Authorization");
  if (!authorization) return new Response(null, { status: 401 });
  let input;
  try {
    input = await request.json();
  } catch {
    return Response.json({ error: "Invalid JSON" }, { status: 400 });
  }
  if (!input || typeof input.session_id !== "string") {
    return Response.json({ error: "Missing lesson" }, { status: 400 });
  }
  const wrapWithInstruction = Object.hasOwn(input, "homework_instruction");
  const procedure = wrapWithInstruction ? "end_lesson_with_homework" : "end_lesson";
  const result = await fetch(
    Deno.env.get("SUPABASE_URL") + "/rest/v1/rpc/" + procedure,
    {
      method: "POST",
      headers: {
        Authorization: authorization,
        apikey: Deno.env.get("SUPABASE_ANON_KEY")!,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        p_session: input.session_id,
        p_grades: input.grades ?? [],
        p_next_tasks: input.next_tasks ?? [],
        p_note: input.note ?? null,
        ...(wrapWithInstruction ? { p_instruction: input.homework_instruction } : {}),
      }),
    },
  );
  if (!result.ok) {
    return Response.json({ error: "Could not finish this lesson" }, {
      status: result.status,
    });
  }
  const session = await result.json();
  // Closing the data record has committed. A durable worker retries if the
  // room service is unavailable or a join is still completing.
  await closePendingRooms(session).catch(() => {});
  return Response.json({ session_id: session });
});
