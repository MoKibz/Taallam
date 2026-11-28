#!/usr/bin/env node
// Isolated fictional public-origin acceptance. Run only against the dedicated demo.
// Dependencies: Playwright, livekit-client and @supabase/supabase-js.
// Set MADRASA_NODE_MODULES, MADRASA_INVITE_FILE and MADRASA_SSH_SOCKET.
// SSH must have a pre-authorised control socket; credentials never appear in output.
const fs = require("node:fs");
const crypto = require("node:crypto");
const { execFileSync } = require("node:child_process");
const { createRequire } = require("node:module");
const path = require("node:path");
for (const key of [
  "MADRASA_NODE_MODULES",
  "MADRASA_INVITE_FILE",
  "MADRASA_SSH_SOCKET",
]) {
  if (!process.env[key])
    throw new Error(`Set ${key} before running this check`);
}
const deps = createRequire(
  path.join(process.env.MADRASA_NODE_MODULES, "placeholder.js"),
);
const { chromium } = deps("playwright");
const sdk = path.join(
  path.dirname(deps.resolve("livekit-client")),
  "livekit-client.umd.js",
);
const realtimeSdk = path.join(
  path.dirname(deps.resolve("@supabase/supabase-js")),
  "umd/supabase.js",
);
const host = "https://madrasa.khubaib.me";
const sshArgs = [
  "-S",
  process.env.MADRASA_SSH_SOCKET,
  "-o",
  "BatchMode=yes",
  "synthetiq-ovh",
];
const ssh = (cmd, input) =>
  execFileSync("ssh", [...sshArgs, cmd], {
    input,
    encoding: "utf8",
    stdio: ["pipe", "pipe", "pipe"],
  });
const sql = (text) =>
  ssh(
    "docker exec -i madrasa-demo-db-1 psql -X -q -v ON_ERROR_STOP=1 -U postgres -d postgres",
    text,
  );
const ids = Object.fromEntries(
  [
    "org",
    "teacher",
    "student",
    "parent",
    "pupil",
    "assignment",
    "lesson",
    "mark",
    "secondMark",
  ].map((k) => [k, crypto.randomUUID()]),
);
const password = crypto.randomBytes(24).toString("hex");
const suffix = crypto.randomBytes(12).toString("hex");
const email = (role) => `acceptance-${suffix}-${role}@madrasa.test`;
const fixture = `begin;
insert into public.organisations(id,name,kind,country) values('${ids.org}','Fictional Acceptance Provider','individual','GB');
insert into auth.users(instance_id,id,aud,role,email,encrypted_password,email_confirmed_at,confirmation_token,recovery_token,email_change_token_new,email_change,raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
values ${["teacher", "student", "parent"].map((role) => `('00000000-0000-0000-0000-000000000000','${ids[role]}','authenticated','authenticated','${email(role)}',extensions.crypt('${password}',extensions.gen_salt('bf')),now(),'','','','','{"provider":"email","providers":["email"]}','{}',now(),now())`).join(",")};
insert into auth.identities(id,provider_id,user_id,identity_data,provider,created_at,updated_at)
values ${["teacher", "student", "parent"].map((role) => `('${ids[role]}','${ids[role]}','${ids[role]}',jsonb_build_object('sub','${ids[role]}','email','${email(role)}','email_verified',true),'email',now(),now())`).join(",")};
insert into public.profiles(id,full_name,role,org_id) values ('${ids.teacher}','Fictional Tutor','teacher','${ids.org}'),('${ids.student}','Fictional Pupil','student',null),('${ids.parent}','Fictional Guardian','parent',null);
insert into public.students(id,profile_id,full_name,track,home_org_id) values('${ids.pupil}','${ids.student}','Fictional Pupil','reading','${ids.org}');
insert into public.guardians(student_id,parent_id,consent_at) values('${ids.pupil}','${ids.parent}',now());
insert into public.assignments(id,student_id,teacher_id,org_id) values('${ids.assignment}','${ids.pupil}','${ids.teacher}','${ids.org}'); commit;`;
const cleanup = `begin;
delete from public.parent_messages where student_id='${ids.pupil}';
delete from public.attendance_edits where student_id='${ids.pupil}';
delete from public.tasks where student_id='${ids.pupil}';
delete from public.notes where student_id='${ids.pupil}';
delete from public.marks where student_id='${ids.pupil}';
delete from public.sessions where student_id='${ids.pupil}';
delete from public.assignments where id='${ids.assignment}' and student_id='${ids.pupil}';
do $$ begin
  if to_regclass('public.enrolments') is not null then
    execute 'delete from public.enrolments where student_id=$1' using '${ids.pupil}'::uuid;
  end if;
end $$;
delete from public.guardians where student_id='${ids.pupil}' and parent_id='${ids.parent}';
delete from private.invites where student_id='${ids.pupil}';
delete from public.students where id='${ids.pupil}';
delete from public.profiles where id in ('${ids.teacher}','${ids.student}','${ids.parent}');
delete from auth.users where id in ('${ids.teacher}','${ids.student}','${ids.parent}');
delete from public.organisations where id='${ids.org}'; commit;`;
const need = (v, m) => {
  if (!v) throw Error(m);
};
let browser,
  created = false,
  lessonCreated = false,
  ended = false,
  stage = "configuration",
  contexts = [],
  pages = [],
  users = [],
  key;
async function api(i, method, route, data, expected = 200) {
  const r = await contexts[i].request.fetch(host + "/api/" + route, {
    method,
    headers: {
      apikey: key,
      Authorization: "Bearer " + (users[i]?.access_token || key),
      Prefer: "return=representation",
    },
    data,
    timeout: 20000,
  });
  need(
    r.status() === expected,
    `unexpected HTTP ${r.status()} (expected ${expected})`,
  );
  const raw = await r.text();
  return raw ? JSON.parse(raw) : null;
}
const instruction = "Practise the assigned line twice before your next lesson.";
async function finish() {
  await api(0, "POST", "functions/v1/end-session", {
    session_id: ids.lesson,
    grades: [],
    homework_instruction: instruction,
    note: "Teacher-only reminder for this fictional lesson.",
    next_tasks: [{ kind: "reading", from_word: "1:1:1", to_word: "1:4:2" }],
  });
  ended = true;
}
(async () => {
  try {
    const invite = fs
      .readFileSync(process.env.MADRASA_INVITE_FILE, "utf8")
      .trim();
    const client = ssh(
      `python3 -c 'import json; print(json.load(open("/etc/madrasa-demo-gate/demo-accounts.json"))["public_key"])'`,
    );
    key = client.trim();
    need(key, "client key unavailable");
    stage = "provision fixture";
    sql(fixture);
    created = true;
    browser = await chromium.launch({
      channel: "chrome",
      headless: true,
      args: [
        "--use-fake-device-for-media-stream",
        "--use-fake-ui-for-media-stream",
        "--autoplay-policy=no-user-gesture-required",
      ],
    });
    for (let i = 0; i < 3; i++) {
      const role = ["teacher", "student", "parent"][i];
      stage = "gate and sign in " + role;
      const ctx = await browser.newContext({
        permissions: [["camera", "microphone"], ["microphone"], []][i],
      });
      contexts.push(ctx);
      await ctx.addInitScript(() => {
        window.pcs = [];
        const Original = window.RTCPeerConnection;
        window.RTCPeerConnection = class extends Original {
          constructor(...a) {
            super(...a);
            window.pcs.push(this);
          }
        };
        window.capture = [];
        const original = navigator.mediaDevices.getUserMedia.bind(
          navigator.mediaDevices,
        );
        navigator.mediaDevices.getUserMedia = (c) => {
          window.capture.push({ audio: !!c.audio, video: !!c.video });
          return original(c);
        };
      });
      const page = await ctx.newPage();
      pages.push(page);
      await page.goto(host + "/invite");
      await page.locator("[name=code]").fill(invite);
      await Promise.all([
        page.waitForURL(host + "/"),
        page.locator("form button").click(),
      ]);
      users.push(
        await api(i, "POST", "auth/v1/token?grant_type=password", {
          email: email(role),
          password,
        }),
      );
      need(users[i].user.id === ids[role], "wrong identity");
    }
    stage = "child device code";
    const code = await api(2, "POST", "rest/v1/rpc/child_device_code", {
      p_student: ids.pupil,
    });
    const redemption = await api(2, "POST", "functions/v1/child-login", {
      code,
    });
    const childSession = await api(2, "POST", "auth/v1/verify", {
      token_hash: redemption.token_hash,
      type: "magiclink",
    });
    need(
      childSession.user.id === ids.student,
      "device login returned wrong pupil",
    );
    await api(2, "POST", "functions/v1/child-login", { code }, 400);
    console.log(
      "PASS guardian device code login, pupil identity and one-use replay refusal",
    );
    stage = "create and mark lesson";
    await api(
      0,
      "POST",
      "rest/v1/sessions",
      {
        id: ids.lesson,
        student_id: ids.pupil,
        teacher_id: ids.teacher,
        org_id: ids.org,
        mode: "online",
        track: "reading",
        from_word: "1:1:1",
        to_word: "1:4:2",
      },
      201,
    );
    lessonCreated = true;
    for (let i = 0; i < 3; i++) {
      stage = "subscribe realtime " + ["teacher", "student", "parent"][i];
      await pages[i].addScriptTag({ path: realtimeSdk });
      await pages[i].evaluate(
        async ({ host, key, token, lesson }) => {
          const client = (window.qaClient = window.supabase.createClient(
            host + "/api",
            key,
          ));
          await client.realtime.setAuth(token);
          window.receivedMarks = [];
          const channel = (window.qaChannel = client.channel(
            "lesson:" + lesson,
            { config: { private: true, broadcast: { ack: true } } },
          ));
          channel.on("broadcast", { event: "mark.add" }, (message) =>
            window.receivedMarks.push(message.payload),
          );
          await new Promise((resolve, reject) =>
            channel.subscribe((status, error) => {
              if (status === "SUBSCRIBED") resolve();
              if (status === "CHANNEL_ERROR" || status === "TIMED_OUT")
                reject(error || Error(status));
            }),
          );
        },
        { host, key, token: users[i].access_token, lesson: ids.lesson },
      );
    }
    stage = "save selected phrase";
    const range = { from_word: "1:4:1", to_word: "1:4:2" };
    const [saved] = await api(0, "PATCH", "rest/v1/sessions?id=eq." + ids.lesson, range);
    need(saved.from_word === range.from_word && saved.to_word === range.to_word, "range did not save");
    const mark = { id: ids.mark, word_id: range.to_word, type: "tajweed" };
    const rows = [mark, { ...mark, id: ids.secondMark, word_id: range.from_word }].map(
      (word) => ({ ...word, student_id: ids.pupil, session_id: ids.lesson, created_by: ids.teacher }),
    );
    await api(0, "POST", "rest/v1/marks", rows, 201);
    await api(0, "POST", "rest/v1/marks", [
      { ...rows[0], id: crypto.randomUUID() },
      { ...rows[1], id: crypto.randomUUID(), word_id: "invalid" },
    ], 400);
    stage = "broadcast persisted mark";
    const sentEvent = await pages[0].evaluate(
      (mark) =>
        window.qaChannel.send({
          type: "broadcast",
          event: "mark.add",
          payload: { payload: mark },
        }),
      mark,
    );
    need(sentEvent === "ok", "teacher broadcast not acknowledged");
    for (let i = 1; i < 3; i++) {
      await pages[i].waitForFunction(
        (id) =>
          window.receivedMarks.some((message) => message.payload?.id === id),
        ids.mark,
        { timeout: 15000 },
      );
    }
    for (let i = 1; i < 3; i++) {
      const marks = await api(
        i,
        "GET",
        "rest/v1/marks?select=id,word_id&session_id=eq." + ids.lesson,
      );
      need(
        marks.length === 2 && rows.every((row) => marks.some((item) => item.id === row.id && item.word_id === row.word_id)),
        "mark not visible to family",
      );
    }
    stage = "reconnect student realtime";
    await pages[1].evaluate(
      async ({ lesson, token }) => {
        await window.qaClient.removeChannel(window.qaChannel);
        await window.qaClient.realtime.setAuth(token);
        const channel = (window.qaChannel = window.qaClient.channel(
          "lesson:" + lesson,
          { config: { private: true, broadcast: { ack: true } } },
        ));
        await new Promise((resolve, reject) =>
          channel.subscribe((status, error) => {
            if (status === "SUBSCRIBED") resolve();
            if (status === "CHANNEL_ERROR" || status === "TIMED_OUT")
              reject(error || Error(status));
          }),
        );
      },
      { lesson: ids.lesson, token: users[1].access_token },
    );
    const recovered = await api(
      1,
      "GET",
      "rest/v1/marks?select=id,word_id&session_id=eq." + ids.lesson,
    );
    need(
      recovered.length === 2 && recovered.some((item) => item.id === ids.mark),
      "mark missing after reconnect",
    );
    console.log(
      "PASS private realtime broadcast to student and parent, persisted mark and student reconnect",
    );
    for (let i = 0; i < 3; i++) {
      const role = ["teacher", "student", "parent"][i];
      stage = "connect " + role;
      const ticket = await api(i, "POST", "functions/v1/livekit-token", {
        session_id: ids.lesson,
      });
      const claim = JSON.parse(
        Buffer.from(ticket.token.split(".")[1], "base64url").toString(),
      );
      const expected = [["microphone", "camera"], ["microphone"], []][i];
      need(
        JSON.stringify(claim.video.canPublishSources) ===
          JSON.stringify(expected) && claim.video.canPublish === (i !== 2),
        "invalid media grant",
      );
      const page = pages[i];
      await page.route("**/__madrasa_acceptance", (r) =>
        r.fulfill({ contentType: "text/html", body: "<body></body>" }),
      );
      await page.goto(host + "/__madrasa_acceptance");
      await page.addScriptTag({ path: sdk });
      await page.evaluate(
        async ({ ticket, role }) => {
          const { Room, RoomEvent } = window.LivekitClient;
          const room = (window.qaRoom = new Room());
          window.seen = [];
          window.qaClosed = false;
          room.on(RoomEvent.Disconnected, () => (window.qaClosed = true));
          room.on(RoomEvent.TrackSubscribed, (track, pub, person) => {
            window.seen.push([person.metadata, track.kind]);
            const el = track.attach();
            el.muted = true;
            document.body.append(el);
            el.play().catch(() => {});
          });
          await room.connect(ticket.url, ticket.token);
          if (role === "teacher")
            await room.localParticipant.setCameraEnabled(true);
          if (role !== "parent")
            await room.localParticipant.setMicrophoneEnabled(true);
        },
        { ticket, role },
      );
    }
    await api(
      1,
      "POST",
      "rest/v1/rpc/join_lesson",
      { p_session: ids.lesson },
      204,
    );
    const expected = [
      [["student", "audio"]],
      [
        ["teacher", "audio"],
        ["teacher", "video"],
      ],
      [
        ["teacher", "audio"],
        ["teacher", "video"],
        ["student", "audio"],
      ],
    ];
    for (let i = 0; i < 3; i++) {
      stage = "media packets " + ["teacher", "student", "parent"][i];
      await pages[i].waitForFunction(
        (w) =>
          w.every((e) =>
            window.seen.some((x) => x[0] === e[0] && x[1] === e[1]),
          ),
        expected[i],
        { timeout: 30000 },
      );
      await pages[i].waitForFunction(
        async (n) => {
          let count = 0;
          for (const pc of window.pcs)
            for (const s of (await pc.getStats()).values())
              if (s.type === "inbound-rtp" && s.packetsReceived > 0) count++;
          return count >= n;
        },
        expected[i].length,
        { timeout: 30000 },
      );
      const cap = await pages[i].evaluate(() => window.capture);
      need(i !== 2 || cap.length === 0, "parent attempted capture");
      need(i !== 1 || !cap.some((c) => c.video), "student attempted video");
    }
    console.log(
      "PASS three-role SDK connections and received RTP; pupil audio only and parent silent",
    );
    stage = "sample receive quality";
    // Scope each report to a subscribed track. Different peer connections
    // can reuse the same browser stats ID.
    const sample = (page) => page.evaluate(async () => {
      const streams = {};
      for (const peer of window.qaRoom.remoteParticipants.values()) {
        for (const pub of peer.trackPublications.values()) {
          const report = await pub.track?.getRTCStatsReport();
          for (const item of report?.values() ?? []) {
            if (item.type === "inbound-rtp" && item.packetsReceived > 0) {
              streams[peer.metadata + "/" + pub.kind] = {
                packets: item.packetsReceived, lost: item.packetsLost ?? 0,
                jitterMs: (item.jitter ?? 0) * 1000, ssrc: item.ssrc };
            }
          }
        }
      }
      return streams;
    });
    let before;
    for (let attempt = 0; attempt < 30; attempt++) {
      before = await Promise.all(pages.map(sample));
      if (expected.every((tracks, i) => tracks.every((t) => before[i][t.join("/")]))) break;
      await new Promise((resolve) => setTimeout(resolve, 500));
    }
    await new Promise((resolve) => setTimeout(resolve, 10000));
    const after = await Promise.all(pages.map(sample));
    for (const [i, tracks] of expected.entries()) {
      const role = ["teacher", "student", "parent"][i];
      for (const track of tracks) {
        const id = track.join("/");
        const start = before[i][id], end = after[i][id];
        need(start && end && end.ssrc === start.ssrc && end.packets > start.packets,
          role + " missing continuous media from " + id);
        const lost = Math.max(0, end.lost - start.lost);
        const total = end.packets - start.packets + lost;
        console.log(role, "receiving", id, total, "packets in 10s;",
          (lost * 100 / total).toFixed(2) + "% lost;",
          end.jitterMs.toFixed(1) + "ms final jitter");
      }
    }
    stage = "toggle teacher camera with pupil and parent connected";
    for (const enabled of [false, true]) {
      await pages[0].evaluate(async (on) => {
        await window.qaRoom.localParticipant.setCameraEnabled(on);
      }, enabled);
      await Promise.all(pages.slice(1).map(page => page.waitForFunction((on) => {
        const teacher = [...window.qaRoom.remoteParticipants.values()]
          .find(p => p.metadata === "teacher");
        if (!teacher) return false;
        const publications = [...teacher.trackPublications.values()];
        const camera = publications.find(p => p.source === "camera");
        const microphone = publications.find(p => p.source === "microphone");
        return Boolean(camera && !camera.isMuted && camera.track) === on &&
          Boolean(microphone && !microphone.isMuted && microphone.track);
      }, enabled, {timeout: 15000})));
    }
    console.log("PASS both family clients observed teacher camera off/on while teacher audio stayed published");
    stage = "finish lesson";
    await finish();
    for (const page of pages)
      await page.waitForFunction(() => window.qaClosed, null, {
        timeout: 15000,
      });
    const [session] = await api(
      0,
      "GET",
      "rest/v1/sessions?select=ended_at,attendance&id=eq." + ids.lesson,
    );
    need(
      session.ended_at && session.attendance === "present",
      "lesson did not end present",
    );
    const [homework] = await api(1, "GET",
      "rest/v1/sessions?select=homework_instruction&id=eq." + ids.lesson);
    need(homework?.homework_instruction === instruction, "pupil did not receive the custom instruction");
    const privateNotes = "rest/v1/notes?select=id&teacher_only=is.true&student_id=eq." + ids.pupil;
    need((await api(0, "GET", privateNotes)).length === 1, "teacher note missing");
    for (const role of [1, 2]) {
      need((await api(role, "GET", privateNotes)).length === 0, "family could read private note");
    }
    const draft = await api(
      0,
      "GET",
      "rest/v1/parent_messages?select=id,status,body,body_simple&session_id=eq." +
        ids.lesson,
    );
    need(draft.length === 1 && draft[0].status === "draft", "draft missing");
    need(draft[0].body === "" && !draft[0].body_simple, "new lesson feedback was prefilled");
    const feedback = "Your child read the assigned passage steadily. Please practise the final phrase together.";
    const message = {
      p_message: draft[0].id,
      p_language: "en",
      p_body: feedback,
      p_simple: null,
    };
    await api(0, "POST", "rest/v1/rpc/save_parent_update_draft", message, 204);
    const filter = "rest/v1/parent_messages?select=id,status,body&id=eq." + draft[0].id;
    const savedFeedback = await api(0, "GET", filter);
    need(savedFeedback.length === 1 && savedFeedback[0].status === "draft" &&
      savedFeedback[0].body === feedback, "teacher's saved draft did not reopen with the same wording");
    for (const role of [1, 2]) {
      const hidden = await api(role, "GET", filter);
      need(hidden.length === 0, "a family account could read unapproved feedback");
    }
    await api(0, "POST", "rest/v1/rpc/send_parent_update", message, 204);
    const sent = await api(
      2,
      "GET",
      "rest/v1/parent_messages?select=id,status,body,approved_by,sent_at&session_id=eq." +
        ids.lesson,
    );
    need(
      sent.length === 1 &&
        sent[0].status === "sent" &&
        sent[0].body === feedback &&
        sent[0].approved_by === ids.teacher &&
        sent[0].sent_at,
      "approved update missing",
    );
    const pupilInbox = await api(1, "GET",
      "rest/v1/parent_messages?select=id&id=eq." + draft[0].id);
    need(pupilInbox.length === 0, "pupil could read the parent’s feedback");
    console.log(
      "PASS lesson closure, attendance and teacher-written feedback visible to the guardian and hidden from the pupil",
    );
  } catch (e) {
    console.error(
      "FAIL at " +
        stage +
        ": " +
        String(e.message)
          .split("\n")[0]
          .replace(/wss?:\/\/\S+/g, "[redacted]"),
    );
    process.exitCode = 1;
  } finally {
    if (created && lessonCreated && !ended && users[0]) {
      try {
        await finish();
        console.log("Open fixture lesson closed");
      } catch {
        console.error("Could not close fixture lesson; retaining fixture");
        process.exitCode = 1;
      }
    }
    for (const p of pages) {
      try {
        await p.evaluate(() => window.qaRoom?.disconnect());
      } catch {}
    }
    await browser?.close();
    if (created && (ended || !lessonCreated)) {
      try {
        sql(cleanup);
        console.log("PASS isolated fixture removed");
      } catch {
        console.error(
          "Fixture cleanup failed; operator intervention required for ID " +
            ids.pupil,
        );
        process.exitCode = 1;
      }
    }
  }
})();
