// Local test companion. All media is generated in memory, without getUserMedia.
const http = require("node:http");
const { execFileSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const { createRequire } = require("node:module");
const deps = createRequire(
  path.resolve(process.argv[2] || ".", "package.json"),
);
const { chromium } = deps("playwright");
const sdk = fs.readFileSync(
  path.join(
    path.dirname(deps.resolve("livekit-client")),
    "livekit-client.umd.js",
  ),
);
const port = 54332;
let browser;
const rooms = new Map();
const server = http.createServer(async (request, response) => {
  try {
    const route = new URL(request.url, "http://localhost").pathname;
    if (request.method === "GET" && route === "/sdk.js") {
      response.writeHead(200, { "Content-Type": "text/javascript" }).end(sdk);
      return;
    }
    if (request.method === "GET" && route === "/") {
      response.end('<html><body><script src="/sdk.js"></script></body></html>');
      return;
    }
    if (
      request.method !== "POST" || request.headers.origin ||
      request.headers["content-type"] !== "application/json"
    ) {
      response.writeHead(403).end();
      return;
    }
    let data = "";
    for await (const chunk of request) {
      data += chunk;
      if (data.length > 16000) throw Error("Too large");
    }
    const { session, url, token } = JSON.parse(data);
    if (route === "/prepare") {
      const device = process.env.MADRASA_SIMULATOR_ID;
      if (!device || !/^[0-9a-f-]{36}$/i.test(device)) {
        throw Error("Set MADRASA_SIMULATOR_ID to the test simulator UDID");
      }
      const tcc = path.join(
        require("node:os").homedir(),
        "Library/Developer/CoreSimulator/Devices",
        device,
        "data/Library/TCC/TCC.db",
      );
      const state = execFileSync("sqlite3", [
        "-readonly",
        tcc,
        "select auth_value from access where client='uk.synthetiq.madrasa.madrasaPlatform' and service='kTCCServiceMicrophone'",
      ], { encoding: "utf8" }).trim();
      if (state !== "0") {
        throw Error(
          "Install the simulator app, then revoke its microphone permission before the test.",
        );
      }
      response.end("microphone denied");
      return;
    }
    if (!/^[a-f0-9-]{36}$/.test(session)) throw Error("Invalid session");
    if (route === "/close") {
      await rooms.get(session)?.close();
      rooms.delete(session);
      response.end("closed");
      return;
    }
    if (
      route !== "/open" ||
      !["localhost", "127.0.0.1"].includes(new URL(url).hostname)
    ) throw Error("Local room required");
    const context = await browser.newContext();
    rooms.set(session, context);
    const page = await context.newPage();
    await page.goto("http://127.0.0.1:" + port);
    await page.evaluate(async ({ url, token }) => {
      const { Room, Track } = window.LivekitClient;
      const room = new Room();
      await room.connect(url, token);
      const canvas = document.createElement("canvas");
      canvas.width = 480;
      canvas.height = 320;
      const g = canvas.getContext("2d");
      function draw() {
        const phase = Date.now() / 1000;
        g.fillStyle = "#183a30";
        g.fillRect(0, 0, 480, 320);
        g.fillStyle = "#e1efda";
        g.font = "bold 34px system-ui";
        g.textAlign = "center";
        g.fillText("Demo teacher", 240, 125);
        g.font = "18px system-ui";
        g.fillText("Synthetic video", 240, 164);
        for (let i = 0; i < 19; i++) {
          const h = 12 + Math.abs(Math.sin(phase * 2 + i * .38)) * 32;
          g.fillStyle = "#b5d3a7";
          g.fillRect(100 + i * 15, 232 - h / 2, 8, h);
        }
      }
      draw();
      setInterval(draw, 100);
      const video = canvas.captureStream(10).getVideoTracks()[0];
      await room.localParticipant.publishTrack(video, {
        source: Track.Source.Camera,
      });
      window.demoMedia = { room, canvas };
    }, { url, token });
    response.end("publishing");
  } catch (error) {
    console.error(
      "Synthetic media request failed:",
      error.message.split("\n")[0],
    );
    response.writeHead(500).end("Synthetic media unavailable");
  }
});
(async () => {
  browser = await chromium.launch({
    channel: "chrome",
    headless: true,
    args: [
      "--use-fake-device-for-media-stream",
      "--autoplay-policy=no-user-gesture-required",
    ],
  });
  server.listen(
    port,
    "127.0.0.1",
    () => console.log("Synthetic teacher ready on localhost"),
  );
})();
process.on("SIGTERM", async () => {
  await browser?.close();
  server.close();
});
