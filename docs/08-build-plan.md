# 08 · Build plan

The work is split into batches so several people or agents can build at the same time without touching the same files. **B0 must finish first.** After that, B1–B4 run in parallel. B5 and B6 come last.

```
B0 Foundation ──┬── B1 Quran reader ──┐
                ├── B2 Live lesson ───┼── B5 Hifz ── B6 Demo polish + brief
                ├── B3 Profile/register┤
                └── B4 Parent ─────────┘
```

Until B1's renderer is ready, other batches use a stub `QuranPage` that shows the word IDs of a page as plain tappable chips. The interface in `05-architecture.md` does not change when the real one arrives.

## Rough timetable (Saturday 09:00–22:30, Sunday until 11:00)

| When | Goal |
|---|---|
| Sat 09:00–10:30 | B0 done and pushed |
| Sat 10:30–15:00 | B1–B4 first working versions |
| **Sat 15:00** | **Checkpoint 1:** a call connects, and a mark made by the teacher shows on the student's device (stub page is fine) |
| Sat 15:00–19:00 | Join everything up; real Quran page inside the lesson; after-lesson steps |
| **Sat 19:00** | **Checkpoint 2:** the full demo script runs once, start to end, however rough |
| Sat 19:00–22:30 | B5, then B6 polish. No new features after 21:00. |
| Sun 08:00–10:30 | Rehearse the demo three times, write the brief, record a backup video |
| **Sun 11:00** | **Submit** |

## B0 · Foundation

- **Owns:** `app/` skeleton, `app/lib/core/`, `app/lib/models/`, `app/lib/data/`, `app/lib/auth/`, `supabase/migrations/`, `supabase/seed.sql`
- **Do:**
  1. Create the Flutter project; add Riverpod, go_router, supabase_flutter; set up localisation with English.
  2. Write the schema from `04-data-model.md` as a migration, with row-level security.
  3. Write `seed.sql` exactly as described in `04-data-model.md`.
  4. Sign-in and a home screen per role (teacher, student, parent, admin), each just a titled placeholder with the signed-in name.
  5. Dart models and repositories for every table.
  6. A stub `QuranPage` widget with the final interface.
  7. A `reset` script that restores the seed data.
- **Done when:** a clean checkout runs, each seed account signs in and lands on its own home screen, and a teacher can see their three students from the database.

## B1 · Quran reader

- **Owns:** `app/lib/quran/`, `app/assets/quran/`
- **Do:**
  1. Get the QCF page fonts, word layout data, word-by-word English meanings and one English translation. Record source and licence in `DISCLOSURES.md` **before** bundling.
  2. Build `QuranData` and the real `QuranPage` to the interface in `05-architecture.md`.
  3. Highlights: start marker, end marker, mistake (red box), repeated mistake (stronger red).
  4. Translation toggle and word meaning popover.
  5. A stand-alone reader screen for students and parents (page swipe, surah jump).
- **Done when:** Al-Fatiha and all of Juz 30 look like the printed mushaf, every word is tappable and reports the right word ID, and translation and meanings show correctly.
- **If behind:** ship Al-Fatiha and the last ten surahs only. Do not hand-edit any text to make it fit.

## B2 · Live lesson

- **Owns:** `app/lib/lesson/`, `supabase/functions/livekit-token/`
- **Do:**
  1. `livekit-token` edge function with the grants table in `05-architecture.md`.
  2. Teacher taps Call → session row → the student's incoming call screen → answer → connected.
  3. Teacher video shown on the student's device; student microphone only.
  4. The realtime contract: page, range, mark add and remove, text hidden, session end. Marks also saved to the table.
  5. Late join and reconnect load the current state from the tables.
  6. Mark type picker and optional note.
  7. Wrap-up sheet: grade the task, set the next task, note, end.
  8. In-person lesson mode: the same marking screen with no call.
- **Done when:** on two real devices, a mark made by the teacher shows on the student's device in well under a second, and dropping and rejoining the call restores every mark.
- **If behind:** skip the note field and the text-hidden toggle. Never skip the token permissions.

## B3 · Profile, patterns, practice, register

- **Owns:** `app/lib/profile/`, `app/lib/register/`, `supabase/functions/end-session/`
- **Do:**
  1. Student profile screen: history, notes, know / don't know, marks on the Quran.
  2. `end-session` function (steps in `05-architecture.md`).
  3. Repeated-word and repeated-type rules as a SQL view.
  4. Student practice list.
  5. Teacher home with "Needs help" and reasons.
  6. Register for a date, with editable entries and an edit log.
  7. Change-teacher action that keeps the profile intact.
- **Done when:** with seed data alone, Ahmed and Maryam show clearly different practice lists, "Needs help" ranks Ahmed first with the reason shown, and the register can be corrected.
- **If behind:** skip know / don't know and the change-teacher screen (keep the data model correct).

## B4 · Parent

- **Owns:** `app/lib/parent/`, message templates in `app/lib/l10n/`
- **Do:**
  1. Parent home: next lesson, attendance, time read, latest update.
  2. Message templates in English, Urdu and Arabic, plus the simple version. A fluent speaker on the team must read the Urdu and Arabic before they ship.
  3. Teacher review screen: see the draft, edit, switch language and simple version, Approve.
  4. The message appears in the parent's app once sent. Read-aloud button.
  5. Invite and consent screen with the text from `06-safety.md`.
  6. Listen-in to a live lesson.
- **Done when:** ending a lesson for Ahmed produces an Urdu draft, the teacher approves it, and it shows on the parent's device with a working simple version.
- **If behind:** drop listen-in first, then read-aloud. Keep approval and at least one non-English language.

## B5 · Hifz

- **Owns:** `app/lib/hifz/`
- **Depends on:** B1, B2, B3
- **Do:**
  1. Tasks of kind sabak, sabqi and manzil; the student's "today" screen shows all three.
  2. Hifz lesson: tabs for the three parts, each graded separately; the text-hidden toggle.
  3. "Memorised so far" view.
- **Done when:** Maryam's lesson can grade a sabak with the text hidden on her device and set tomorrow's sabak.
- **If behind:** one hifz task kind (sabak) with the text-hidden toggle is enough for the demo.

## B6 · Demo polish and brief

- **Owns:** everything visual, plus the brief
- **Do:**
  1. One pass for consistent colours, spacing, text sizes and empty states.
  2. Run the demo script from `07-hackathon.md` end to end on the real devices and fix whatever breaks.
  3. Check every hard rule in `AGENTS.md` is true in the build.
  4. Write the brief and finish `DISCLOSURES.md`.
  5. Record the backup video.
- **Done when:** the demo has run cleanly three times in a row.

## Order to cut things if time runs out

Cut from the top first:

1. Teacher directory and join requests
2. IndoPak layout
3. Know / don't know list
4. Read-aloud
5. Parent listen-in
6. Sabqi and manzil tabs (keep sabak)
7. Arabic templates (keep Urdu)

**Never cut:** the live red box, the register with a correction, the teacher-approved parent update, two children with different practice, and the student-audio-only rule.
