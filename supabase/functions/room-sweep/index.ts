import { closePendingRooms } from "../_shared/media_rooms.ts";
Deno.serve(async (request) => {
  const secret = Deno.env.get("ROOM_SWEEP_KEY");
  if (
    request.method !== "POST" || !secret ||
    request.headers.get("X-Room-Sweep-Key") !== secret
  ) {
    return new Response(null, { status: 403 });
  }
  try {
    await closePendingRooms();
    return new Response(null, { status: 204 });
  } catch {
    return new Response(null, { status: 503 });
  }
});
