// Dedicated loopback LiveKit only. Starts and stops its own server on ephemeral ports.
// deno test --allow-env --allow-net --allow-read --allow-write --allow-run=livekit-server room_lifecycle_test.ts
import { roomCommand } from "../_shared/media_rooms.ts";
import { signRoomToken } from "./index.ts";

function port() {
  const listener = Deno.listen({ hostname: "127.0.0.1", port: 0 });
  const value = listener.addr.port;
  listener.close();
  return value;
}
const delay = (ms: number) =>
  new Promise<void>((resolve) => setTimeout(resolve, ms));
async function waitFor(test: () => Promise<boolean>, message: string) {
  const until = Date.now() + 7000;
  while (Date.now() < until) {
    if (await test()) return;
    await delay(50);
  }
  throw new Error(message);
}

Deno.test("ending an isolated room disconnects a participant and its previous ticket cannot reopen it", async () => {
  const dir = await Deno.makeTempDir();
  const signal = port(), media = port(), tcp = port();
  const key = "qa", secret = crypto.randomUUID() + crypto.randomUUID();
  const session = crypto.randomUUID();
  const config = dir + "/livekit.yml";
  await Deno.writeTextFile(
    config,
    JSON.stringify({
      port: signal,
      bind_addresses: ["127.0.0.1"],
      room: { auto_create: false },
      rtc: { node_ip: "127.0.0.1", tcp_port: tcp, udp_port: media },
      keys: { [key]: secret },
    }),
    { mode: 0o600 },
  );
  const root = "http://127.0.0.1:" + signal;
  const values: Record<string, string> = {
    LIVEKIT_API_KEY: key,
    LIVEKIT_API_SECRET: secret,
    LIVEKIT_ADMIN_URL: root,
  };
  const old: Record<string, string | undefined> = {};
  for (const [k, v] of Object.entries(values)) {
    old[k] = Deno.env.get(k);
    Deno.env.set(k, v);
  }
  const child = new Deno.Command("livekit-server", {
    args: ["--config", config],
    stdout: "null",
    stderr: "null",
  }).spawn();
  let socket: WebSocket | undefined;
  let retry: WebSocket | undefined;
  try {
    await waitFor(async () => {
      try {
        const r = await fetch(root);
        await r.body?.cancel();
        return r.ok;
      } catch {
        return false;
      }
    }, "Isolated media server did not start");
    // Repeated joins by different roles may independently request the same room.
    await roomCommand("CreateRoom", session);
    await roomCommand("CreateRoom", session);
    const ticket = await signRoomToken(
      key,
      secret,
      "fictional-pupil",
      session,
      "student",
    );
    const query = new URLSearchParams({
      access_token: ticket,
      protocol: "15",
      sdk: "js",
      version: "2.0.0",
    });
    const url = "ws://127.0.0.1:" + signal + "/rtc?" + query;
    socket = new WebSocket(url);
    socket.binaryType = "arraybuffer";
    let joined = false, disconnected = false;
    socket.onmessage = (e) => {
      if (e.data instanceof ArrayBuffer && new Uint8Array(e.data)[0] === 10) {
        joined = true;
      }
    };
    socket.onclose = () => {
      disconnected = true;
    };
    await waitFor(
      () => Promise.resolve(joined),
      "Expected the participant join response",
    );
    await roomCommand("DeleteRoom", session);
    await waitFor(
      () => Promise.resolve(disconnected),
      "Server did not disconnect the participant",
    );
    await roomCommand("DeleteRoom", session);
    retry = new WebSocket(url);
    let reopened = false, refused = false;
    retry.onopen = () => {
      reopened = true;
    };
    retry.onerror = () => {
      refused = true;
    };
    retry.onclose = () => {
      refused = true;
    };
    await waitFor(
      () => Promise.resolve(refused),
      "Closed room accepted the old participant ticket",
    );
    if (reopened) throw new Error("The ticket reopened the deleted room");
  } finally {
    socket?.close();
    retry?.close();
    try {
      child.kill("SIGTERM");
    } catch { /* Already stopped. */ }
    await child.status;
    for (const k of Object.keys(values)) {
      if (old[k] === undefined) Deno.env.delete(k);
      else Deno.env.set(k, old[k]!);
    }
    await Deno.remove(dir, { recursive: true });
  }
});
