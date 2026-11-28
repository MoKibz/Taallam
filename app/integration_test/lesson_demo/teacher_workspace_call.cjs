// A local Flutter web build and the seeded local stack are required. Chrome
// supplies synthetic devices. The test opens two independent app sessions.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { createRequire } = require("node:module");
const { chromium } = createRequire(
  path.resolve(process.argv[2], "package.json"),
)("playwright");
const origin = process.argv[3];
const env = Object.fromEntries(
  fs.readFileSync(process.argv[4], "utf8").split(/\r?\n/).filter((s) =>
    s.includes("=")
  ).map((s) => [s.slice(0, s.indexOf("=")), s.slice(s.indexOf("=") + 1)]),
);
const api = env.SUPABASE_URL, key = env.SUPABASE_ANON_KEY;
for (const url of [origin, api]) {
  assert(["localhost", "127.0.0.1"].includes(new URL(url).hostname));
}
const password = "Madrasa-Demo-2026!";
let browser, teacherToken, active, teacher, pupil;
async function request(route, body) {
  const res = await fetch(api + route, {
    method: body ? "POST" : "GET",
    headers: {
      apikey: key,
      Authorization: "Bearer " + (teacherToken || key),
      "Content-Type": "application/json",
    },
    body: body && JSON.stringify(body),
  });
  if (!res.ok) {
    throw Error(
      "Local API returned " + res.status + " for " + route.split("?")[0],
    );
  }
  return res.json();
}
async function pageFor(role) {
  const context = await browser.newContext({
    viewport: { width: role === "teacher" ? 1340 : 420, height: 880 },
    permissions: role === "teacher" ? ["camera", "microphone"] : ["microphone"],
  });
  await context.addInitScript(() => {
    const Native = window.RTCPeerConnection;
    window.lessonPeers = [];
    window.RTCPeerConnection = class extends Native {
      constructor(...args) {
        super(...args);
        window.lessonPeers.push(this);
      }
    };
  });
  const p = await context.newPage();
  p.setDefaultTimeout(18000);
  p.on(
    "pageerror",
    (e) => console.log("Flutter page error:", e.message.slice(0, 180)),
  );
  await p.goto(origin + "/?view=" + role);
  const sem = p.locator("flt-semantics-placeholder");
  await sem.waitFor({ state: "attached", timeout: 90000 });
  await sem.evaluate((e) => e.click());
  return p;
}
async function capture(page, name) {
  const directory = process.env.MADRASA_SIMULATED_CAPTURE_DIR;
  if (directory) {
    fs.mkdirSync(directory, { recursive: true });
    await page.screenshot({ path: path.join(directory, name + ".png") });
  }
}
async function login(p, user) {
  const fields = p.getByRole("textbox");
  await fields.first().waitFor();
  for (const [index, value] of [user + "@madrasa.test", password].entries()) {
    await fields.nth(index).click();
    await p.waitForTimeout(350);
    await p.keyboard.press("ControlOrMeta+a");
    await p.keyboard.insertText(value);
    await p.waitForTimeout(300);
  }
  await p.getByRole("button", { name: "Sign in", exact: true }).click();
}
// Flutter Web appends a visible hover tooltip to a control's accessible name.
const button = (p, name) =>
  p.getByRole("button", {
    name: new RegExp("^" + name + "(?: " + name + ")?$"),
  });
async function press(p, name) {
  await button(p, name).first().click();
}
async function ready(fn, message) {
  const due = Date.now() + 18000;
  while (Date.now() < due) {
    const value = await fn();
    if (value) return value;
    await new Promise((r) => setTimeout(r, 100));
  }
  throw Error(message);
}
async function main() {
  teacherToken = (await request("/auth/v1/token?grant_type=password", {
    email: "amina@madrasa.test",
    password,
  })).access_token;
  const t = (await request("/auth/v1/user")).id;
  const current = () =>
    request(
      "/rest/v1/sessions?select=id,student_id,current_page,from_word,to_word,joined_at&teacher_id=eq." +
        t + "&ended_at=is.null",
    );
  assert.equal(
    (await current()).length,
    0,
    "Reserve the teacher before starting this test",
  );
  browser = await chromium.launch({
    channel: "chrome",
    headless: true,
    args: [
      "--use-fake-ui-for-media-stream",
      "--use-fake-device-for-media-stream",
      "--autoplay-policy=no-user-gesture-required",
    ],
  });
  teacher = await pageFor("teacher");
  await login(teacher, "amina");
  // Select Ahmed explicitly so the rehearsal also works after other completed calls.
  await teacher.getByRole("button", { name: /^Students/ }).first().click();
  await teacher.getByRole("button", { name: /Ahmed/ }).first().click();
  await press(teacher, "Call");
  active = await ready(
    async () => (await current())[0]?.id,
    "Active session missing",
  );
  console.log("Teacher opened", active);
  pupil = await pageFor("family");
  await login(pupil, "ahmed");
  await button(pupil, "Answer").last().click();
  await ready(
    async () => (await current())[0]?.joined_at,
    "Student did not join",
  );
  const studentId = (await current())[0].student_id;
  await teacher.waitForFunction(() =>
    window.lessonPeers.some((p) =>
      p.connectionState === "connected" && p.getSenders().some((s) =>
        s.track?.kind === "video"
      ) && p.getSenders().some((s) => s.track?.kind === "audio")
    )
  );
  await teacher.evaluate(() =>
    window.lessonPublisher = window.lessonPeers.find((p) =>
      p.getSenders().some((s) => s.track?.kind === "video")
    )
  );
  // Word buttons are labelled "<word>, At-Tariq, ayah 4"; 86:4:6 is the last
  // word of that ayah and Ahmed's repeated word in the seed.
  const word = teacher.getByRole("button", { name: /, At-Tariq, ayah 4$/ })
    .last();
  await word.evaluate((el) => el.click());
  await button(teacher, "Pronunciation 2").waitFor();
  await teacher.waitForTimeout(400);
  await teacher.keyboard.press("Escape");
  await button(teacher, "Pronunciation 2").waitFor({ state: "detached" });
  await word.evaluate((el) => el.click());
  await button(teacher, "Pronunciation 2").waitFor();
  await teacher.waitForTimeout(400);
  await capture(teacher, "wide-picker");
  await teacher.keyboard.press("2");
  const marks = () =>
    request("/rest/v1/marks?select=id,type,word_id&session_id=eq." + active);
  await ready(
    async () =>
      (await marks()).some((row) =>
        row.word_id === "86:4:6" && row.type === "pronunciation"
      ),
    "Keyboard marking failed",
  );
  await button(teacher, "Pronunciation 2").waitFor({ state: "detached" });
  await teacher.waitForTimeout(400);
  await teacher.keyboard.press("ArrowLeft");
  await ready(
    async () => (await current())[0].current_page !== 591,
    "Page did not turn",
  );
  const before = (await current())[0];
  await capture(teacher, "wide-lesson");
  await capture(pupil, "student-call");
  await press(teacher, "Workspace");
  await teacher.getByRole("button", { name: /^Updates/ }).first().click();
  assert(
    await teacher.evaluate(() =>
      lessonPublisher.connectionState === "connected" &&
      lessonPublisher.getSenders().some((s) =>
        s.track?.kind === "video" && s.track.readyState === "live"
      )
    ),
  );
  await capture(teacher, "wide-bubble");
  await press(teacher, "Mute");
  await ready(
    () =>
      teacher.evaluate(() =>
        lessonPublisher.getSenders().some((s) =>
          s.track?.kind === "audio" && !s.track.enabled
        )
      ),
    "Teacher audio sender stayed enabled while muted",
  );
  await press(teacher, "Unmute");
  await ready(
    () =>
      teacher.evaluate(() =>
        lessonPublisher.getSenders().some((s) =>
          s.track?.kind === "audio" && s.track.enabled
        )
      ),
    "Teacher did not resume sending audio",
  );
  await teacher.getByRole("button", { name: /^Students/ }).first().click();
  await teacher.getByRole("button", { name: /Maryam/ }).first().click();
  await press(teacher, "Call");
  assert.deepEqual(await current(), [before]);
  assert.equal((await marks()).length, 1);
  assert(
    await teacher.evaluate(() =>
      lessonPublisher.connectionState === "connected" &&
      lessonPeers.filter((p) =>
          p.getSenders().some((s) => s.track?.kind === "video")
        ).length === 1
    ),
  );
  await press(teacher, "Workspace");
  await press(teacher, "Back to lesson");
  await button(teacher, "Workspace").waitFor();
  await teacher.keyboard.press("ArrowRight");
  await ready(
    async () => (await current())[0].current_page === 591,
    "Restored page controls failed",
  );
  await teacher.keyboard.press("m");
  await button(teacher, "Unmute").waitFor();
  await teacher.keyboard.press("m");
  await press(teacher, "Camera");
  await button(teacher, "Camera off").waitFor();
  await press(teacher, "Camera off");
  await button(teacher, "Camera").waitFor();
  await teacher.setViewportSize({ width: 420, height: 880 });
  await button(teacher, "Lesson tools").waitFor();
  await capture(teacher, "phone-lesson");
  await press(teacher, "Workspace");
  const compactBubble = teacher.getByRole("button", {
    name: /^Back to lesson/,
  });
  await compactBubble.waitFor();
  await capture(teacher, "phone-bubble");
  await compactBubble.click();
  await button(teacher, "Lesson tools").waitFor();
  assert(
    await teacher.evaluate(() =>
      lessonPublisher.connectionState === "connected" &&
      lessonPublisher.getSenders().some((s) => s.track?.kind === "video")
    ),
  );
  await press(teacher, "Finish");
  await teacher.getByRole("textbox", { name: "Optional note" }).waitFor();
  const grades = teacher.getByRole("radio", { name: "Done", exact: true }).or(
    teacher.getByRole("checkbox", { name: "Done", exact: true }),
  );
  for (const grade of await grades.all()) await grade.click();
  await button(teacher, "Finish").last().click();
  await ready(
    async () => (await current()).length === 0,
    "Finish did not close lesson",
  );
  await pupil.getByText("Finished", { exact: true }).waitFor();
  const ended = (await request(
    "/rest/v1/sessions?select=ended_at,student_id&id=eq." + active,
  ))[0];
  assert(ended.ended_at && ended.student_id === studentId);
  console.log(
    "PASS persistent teacher lesson, synthetic audio/video, mute/camera, selection, keyboard, end and student Finished",
  );
  active = null;
}
main().catch(async (e) => {
  console.error(e.message);
  if (teacher) {
    console.error(
      (await teacher.locator("body").ariaSnapshot()).slice(0, 3300),
    );
  }
  if (pupil) {
    console.error((await pupil.locator("body").ariaSnapshot()).slice(0, 900));
  }
  process.exitCode = 1;
}).finally(async () => {
  if (active) {
    await request("/functions/v1/end-session", { session_id: active }).catch(
      () => {},
    );
  }
  await browser?.close();
});
