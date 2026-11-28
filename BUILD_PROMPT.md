# BUILD PROMPT — Madrasa Platform

You are the **lead engineer** for this build. Your project folder is:

```
/Users/khubaibshakh/Documents/madrasa-platform
```

It currently holds planning documents only. There is no app code. Your job is to understand the product fully, then build the working app described below, using subagents for the bulk of the work.

Work in two phases. **Do not write any code in Phase 1.**

---

## PHASE 1 — Understand

### 1.1 Read these files, in this order, completely

| # | Path | What it holds |
|---|---|---|
| 1 | `/Users/khubaibshakh/Documents/madrasa-platform/AGENTS.md` | Hard rules, how to work, definition of done |
| 2 | `/Users/khubaibshakh/Documents/madrasa-platform/docs/01-product.md` | What the product is, who uses it, why |
| 3 | `/Users/khubaibshakh/Documents/madrasa-platform/docs/02-flows.md` | Step-by-step flows for every role |
| 4 | `/Users/khubaibshakh/Documents/madrasa-platform/docs/03-features.md` | Feature specs, tagged MUST / SHOULD / LATER |
| 5 | `/Users/khubaibshakh/Documents/madrasa-platform/docs/04-data-model.md` | **Source of truth** for tables, columns, word IDs, access rules, seed data |
| 6 | `/Users/khubaibshakh/Documents/madrasa-platform/docs/05-architecture.md` | **Source of truth** for stack, folder layout, call permissions, realtime events |
| 7 | `/Users/khubaibshakh/Documents/madrasa-platform/docs/06-safety.md` | Child-safety rules and how each is enforced |
| 8 | `/Users/khubaibshakh/Documents/madrasa-platform/docs/07-hackathon.md` | Event rules, the three challenges, the demo script |
| 9 | `/Users/khubaibshakh/Documents/madrasa-platform/docs/08-build-plan.md` | The work batches B0–B6, what each owns, when each is done |
| 10 | `/Users/khubaibshakh/Documents/madrasa-platform/docs/09-open-questions.md` | Undecided things, each with a default to use |
| 11 | `/Users/khubaibshakh/Documents/madrasa-platform/DISCLOSURES.md` | Log you must keep of every library and data source |
| 12 | `/Users/khubaibshakh/Documents/madrasa-platform/madrasa-platform-flow.png` | One-picture summary of the whole flow (look at it) |

Ignore the `old-idea/` folder. It describes an earlier version and is out of date.

### 1.2 The product in short (the docs are the full version; if they disagree with this, the docs win)

**What it is.** An app that connects madrasas and Quran teachers with students online, in the UK and abroad. A teacher calls a student like a WhatsApp call. Both see the same Quran page. As the child reads or recites, the teacher taps any word they get wrong, and a red box appears on the child's screen at once. When the lesson ends, the app marks attendance, saves the mistakes to the student's profile, sets the next lesson, and drafts a short update for the parent that the teacher approves before it is sent.

**Who uses it.**
- **Madrasa:** signs up, adds its own teachers and pupils.
- **Individual teacher:** signs up alone; treated as an organisation of one.
- **Teacher:** calls students, marks the Quran, sets lessons, approves parent messages.
- **Student:** answers the call, reads or recites, sees marks live, practises between lessons.
- **Parent:** accepts the invite, can listen in silently, sees progress and updates in their language.

**Two ways a student arrives.** A madrasa pupil who attends the mosque about 2 days a week and uses the app on the other days with the same teacher (hybrid). Or a new family who finds a madrasa or teacher on the platform.

**Two things to learn.**
- **Reading:** Arabic text that looks like the printed mushaf, with English translation and the meaning of each word on tap.
- **Hifz (memorising):** the sabak (new lesson) / sabqi (recent revision) / manzil (old revision) method.

**The loop.** Link student to teacher → student profile → pick reading or hifz → live lesson → after-lesson steps saved back to the profile → repeat. A lesson can also be **in person** at the mosque: the teacher marks on their own device with no call, and the same after-lesson steps run.

### 1.3 Hard rules (never break these)

1. Only the teacher has a camera. The student is audio only and sees the teacher's video. The student app never requests camera permission. Enforce this in the server-issued call token, not only in the UI.
2. No screen sharing. No private text chat between a teacher and a child.
3. The profile belongs to the student. Marks, tasks, notes and progress are keyed by `student_id`. Changing teacher never changes or hides progress.
4. Every mistake mark is stored by word ID `surah:ayah:word` (for example `1:4:2`), never by page or pixel position.
5. A parent can listen in to any live lesson of their child, with no microphone and no camera.
6. Recordings expire 48 hours after the lesson (columns exist now; recording itself is built later).
7. A teacher approves every parent message before it is sent.
8. Quran text, translation and word meanings come only from licensed data files. Never type, edit or generate them, and never use an AI model for them.
9. Made-up people only in seed data, tests and screenshots.
10. No AI or LLM features anywhere. Patterns and practice are plain rules.

### 1.4 Tech stack

- **App:** Flutter (stable), one codebase for iOS, Android, macOS and Windows. Riverpod for state, go_router for routing.
- **Backend:** Supabase (Postgres, Auth, Realtime, Edge Functions).
- **Calls:** LiveKit (`livekit_client`).
- **Quran data:** bundled assets: QCF page fonts, word layout, word-by-word English meanings, one English translation. Source: Quranic Universal Library (QUL). Check and record every licence.

### 1.5 Report back before building

After reading, reply with:
1. A summary of the product in your own words (10 lines at most).
2. The build order you will follow and which parts you will give to subagents.
3. A check of this machine: is Flutter installed and working (`flutter doctor`), is git available, is the Supabase CLI available?
4. Anything you need from me. You will need at least:
   - a **Supabase** project URL and anon key (for `app/.env`), and access to run migrations;
   - **LiveKit** URL, API key and secret (needed from batch B2 onwards).

Then **wait for my reply** before starting Phase 2. If I say "go" without keys, build everything that does not need them and stop at the first step that does.

---

## PHASE 2 — Build

### 2.1 How to use subagents

You are the lead. **You do the thinking; subagents do the handiwork.**

**You, the lead, personally do:**
- All design decisions, and anything that touches a contract in `docs/04-data-model.md` or `docs/05-architecture.md`.
- Batch B0 (the foundation), because everything else depends on it being right.
- Writing a precise brief for each subagent.
- Reading and checking every subagent's work before accepting it: run it, read the diff, test it against the hard rules.
- Joining the batches together and running the full demo script.
- Use your highest reasoning effort for these.

**Subagents do:**
- The bulk coding of batches B1, B2, B3 and B4, **in parallel**, one subagent per batch.
- Rough, repetitive and mechanical work: Dart model classes, repositories, localisation files, seed SQL, data conversion scripts, boilerplate screens, tests.
- Research tasks with a clear answer: finding the right data files and their licences, checking a package's API.

**Rules for every subagent brief:**
- Tell it to read `AGENTS.md` and all of `docs/` first.
- Name its batch and list the exact folders it owns. It must not edit files outside them, except to add (not rewrite) shared code in `app/lib/core/`, `app/lib/models/` and `app/lib/data/`.
- Copy in the "Do" list and the "Done when" line for its batch from `docs/08-build-plan.md`.
- Tell it to use the interfaces and names in `docs/04` and `docs/05` exactly, and to report back, not improvise, if one does not fit.
- Tell it to finish with: what works, what does not, what it did not test.

**Never accept a subagent's report as proof.** Check the code and run it yourself. If two subagents need the same change to a shared file, you make that change.

### 2.2 Build order

```
B0 Foundation (you) ──┬── B1 Quran reader   (subagent) ──┐
                      ├── B2 Live lesson    (subagent) ──┤
                      ├── B3 Profile/register (subagent) ┼── B5 Hifz ── B6 Polish + brief (you)
                      └── B4 Parent         (subagent) ──┘
```

1. **B0**, yourself. Commit it. Confirm it meets its "Done when" line.
2. **B1, B2, B3, B4** in parallel with subagents. Until B1's real renderer lands, the others use the stub `QuranPage` from B0.
3. **Checkpoint 1:** on two devices or simulators, a call connects and a mark made by the teacher shows on the student's side. Fix until true.
4. **Integrate:** real Quran page inside the lesson; ending a lesson runs the after-lesson steps.
5. **Checkpoint 2:** the full demo script in `docs/07-hackathon.md` runs start to end.
6. **B5** (hifz), then **B6** (polish, rule check, brief).

If time is short, cut in the order given at the bottom of `docs/08-build-plan.md`. Never cut the items it lists under "Never cut".

### 2.3 Files to create

This is the target tree. Paths are relative to `/Users/khubaibshakh/Documents/madrasa-platform/`. File names inside a feature folder may vary where sensible, but the folders, the shared interfaces and everything under `supabase/` must match.

```
app/                                        Flutter project (flutter create)
  pubspec.yaml
  .env.example                              SUPABASE_URL, SUPABASE_ANON_KEY, LIVEKIT_URL (no secrets)
  assets/quran/                             [B1] fonts/, layout/, meanings/, translation/
  lib/
    main.dart
    core/                                   [B0]
      app.dart                              MaterialApp.router, theme, locale
      router.dart                           go_router with role-based redirects
      supabase_client.dart
      theme.dart
      widgets/                              shared buttons, cards, empty states
    l10n/                                   [B0] app_en.arb  ·  [B4] app_ur.arb, app_ar.arb
    models/                                 [B0] one class per table in docs/04
      organisation.dart  profile.dart  student.dart  guardian.dart  assignment.dart
      session.dart  mark.dart  task.dart  note.dart  know_item.dart
      parent_message.dart  join_request.dart
    data/                                   [B0] repositories
      organisations_repo.dart  students_repo.dart  sessions_repo.dart  marks_repo.dart
      tasks_repo.dart  notes_repo.dart  messages_repo.dart
    auth/                                   [B0]
      sign_in_screen.dart  role_home_redirect.dart
    quran/                                  [B0 stub, B1 real]
      quran_page.dart                       QuranPage widget (interface in docs/05)
      quran_data.dart                       pageOf, meaningOf, translationOf, wordsInRange
      word_id.dart                          parse, compare, range helpers
      reader_screen.dart                    stand-alone reader with translation + meanings
    lesson/                                 [B2]
      call_controller.dart                  LiveKit room, role-based publish rules
      lesson_channel.dart                   realtime events from docs/05
      teacher_lesson_screen.dart            page, range, marking, wrap-up
      student_lesson_screen.dart            follows the teacher, shows teacher video
      incoming_call_screen.dart
      mark_type_sheet.dart  wrap_up_sheet.dart
      in_person_lesson_screen.dart          same marking, no call
    profile/                                [B3]
      student_profile_screen.dart  lesson_history.dart  notes_section.dart
      know_items_section.dart  practice_screen.dart  patterns.dart
    register/                               [B3]
      teacher_home_screen.dart              students + "Needs help"
      register_screen.dart                  editable attendance for a date
    parent/                                 [B4]
      parent_home_screen.dart  consent_screen.dart  messages_screen.dart
      message_review_screen.dart            teacher: edit, language, simple version, Approve
      message_templates.dart                builds drafts from lesson data
      listen_in_screen.dart
    hifz/                                   [B5]
      hifz_today_screen.dart  hifz_lesson_tabs.dart  memorised_view.dart

supabase/
  config.toml
  migrations/
    0001_schema.sql                         [B0] every table in docs/04
    0002_rls.sql                            [B0] access rules in docs/04
    0003_views.sql                          [B3] repeated words, repeated types, needs-help
  seed.sql                                  [B0] made-up data exactly as docs/04 describes
  functions/
    livekit-token/index.ts                  [B2] grants table in docs/05
    end-session/index.ts                    [B3] after-lesson steps in docs/05

scripts/
  reset_seed.sh                             [B0] restores the seed data
  fetch_quran_data.*                        [B1] downloads/converts the licensed data files

BRIEF.md                                    [B6] the one-page hackathon brief (docs/07)
DISCLOSURES.md                              keep updated throughout
```

### 2.4 Contracts you must match exactly

**Word ID:** text `surah:ayah:word`, 1-based. Parse to three integers to compare; never sort as text.

**QuranPage interface:**
```dart
QuranPage(
  page: 1,
  layout: MushafLayout.madani15,
  highlights: Map<String, WordHighlight>,   // wordId -> start | end | mistake | repeated
  hidden: false,
  onWordTap: (String wordId) {},
  onWordLongPress: (String wordId) {},
)
```

**Mistake types:** `tajweed`, `pronunciation`, `forgot`, `wrong_word`, `stop`.

**Task kinds:** `reading`, `sabak`, `sabqi`, `manzil`. **Task status:** `set`, `done`, `needs_repeat`.

**Call room:** `lesson-{session_id}`. Token grants: teacher publishes camera + microphone; student publishes microphone only; parent publishes nothing; anyone else is refused.

**Realtime channel** `lesson:{session_id}`, teacher sends, others listen:

| Event | Payload |
|---|---|
| `page.goto` | `{ "page": 582 }` |
| `range.set` | `{ "from_word": "90:1:1", "to_word": "90:10:4" }` |
| `mark.add` | `{ "id": "<uuid>", "word_id": "90:4:3", "type": "pronunciation", "note": null }` |
| `mark.remove` | `{ "id": "<uuid>" }` |
| `text.hidden` | `{ "hidden": true }` |
| `session.end` | `{}` |

Broadcast first, then write to the database. On late join or reconnect, load state from the tables, then listen.

**Pattern rules:** a *repeated word* is the same word ID marked in 2 or more sessions in the last 30 days. A *repeated type* is one type making up more than half of a student's marks over their last 5 sessions (minimum 6 marks).

**Seed data:** organisations "Al-Noor Madrasa" and "Ustadh Bilal"; teachers Ustadha Amina, Ustadh Yusuf, Ustadh Bilal; Ustadha Amina's students Ahmed (reading, mostly `tajweed`, one word marked in three sessions), Maryam (hifz, mostly `forgot`) and Zayd (clean record); one parent each with languages `ur`, `ar`, `en`. Full detail in `docs/04-data-model.md`.

### 2.5 Working rules

- **Commit as work is actually finished**, with honest messages, at least once per batch. Do not backdate, reorder or artificially split commits. This is being built at a hackathon whose rules require the code to be written during the event and prior work to be disclosed.
- **Add every library, font, dataset and service to `DISCLOSURES.md`** with its licence, at the time you add it. Record Quran data licences before bundling the files.
- **Never commit secrets.** Supabase anon key goes in `app/.env` (git-ignored). The LiveKit secret exists only as an edge function secret.
- **Use defaults from `docs/09-open-questions.md`** for anything undecided. Add new questions there; do not invent answers.
- **If you change a contract**, update the doc in the same commit and tell me.
- **Do not add features** that are not in the docs.
- **Every user-facing string is localised.** Urdu and Arabic message templates must be marked "needs a fluent speaker to check" in your final report; do not claim they are correct.
- **Plain UI first.** Make each flow work end to end before any visual polish.

### 2.6 Finished means

All of these are true, and you have checked each one yourself:

1. A clean checkout runs with the seed data.
2. Each seed account signs in and reaches its own home screen.
3. The teacher calls Ahmed, the call connects, the student sees the teacher's video, and the student publishes audio only.
4. A mark made by the teacher appears on the student's device in under a second, and survives a reconnect.
5. Ending the lesson marks the register, saves the marks, sets the next task, and creates a draft parent message in the parent's language.
6. The teacher can correct a register entry and approve the message; it then shows on the parent's device, with a simple version.
7. Ahmed and Maryam have visibly different practice lists, and the teacher home ranks Ahmed first under "Needs help" with the reason.
8. The Quran page looks like the printed mushaf for Al-Fatiha and Juz 30, with translation and word meanings.
9. An in-person lesson works with no call.
10. A hifz lesson can grade a sabak with the text hidden on the student's device.
11. `DISCLOSURES.md` is complete and `BRIEF.md` is written.

### 2.7 Final report

End with a plain report:
- What works, checked by you, against the 11 points above.
- What does not work or was cut, and why.
- What you could not test (for example, real phones).
- What I must do by hand.
- Every contract change you made.

Be exact. If something is untested, say untested.
