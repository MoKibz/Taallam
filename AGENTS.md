# AGENTS.md — read this first

You are helping build **Madrasa Platform** (working name): an app that connects madrasas and Quran teachers with students online. A teacher calls a student, both see the same Quran, and the teacher marks mistakes live as the child reads or recites. Everything is saved to the student's profile.

This file is the entry point for every coding agent. Read it fully, then read the docs it points to **before writing code**.

## Read order

| File | What it gives you |
|---|---|
| `docs/01-product.md` | What the product is, who uses it, why |
| `docs/02-flows.md` | Step-by-step user flows for every role |
| `docs/03-features.md` | Feature specs: Quran reader, hifz, live lesson, profile, parent updates |
| `docs/04-data-model.md` | Database tables and the word ID format. **Source of truth for data.** |
| `docs/05-architecture.md` | Tech stack, folder layout, realtime events. **Source of truth for contracts.** |
| `docs/06-safety.md` | Child-safety rules. These are not optional. |
| `docs/07-hackathon.md` | The event, its rules, and the demo we must be able to run |
| `docs/08-build-plan.md` | Work batches. Pick one, stay inside it. |
| `docs/09-open-questions.md` | Things not decided yet. Do not guess; use the stated default. |

`madrasa-platform-flow.png` in the project root is the one-picture summary of the whole flow.

## Hard product rules

These hold everywhere in the code. If a task seems to need breaking one, stop and ask.

1. **Only the teacher has a camera.** The student is audio only. The student and a listening parent see the teacher's video. The student role never requests camera permission.
2. **No screen sharing. No private text chat** between a teacher and a child.
3. **The profile belongs to the student.** Marks, tasks, notes and progress are keyed by `student_id`, never by teacher. Changing teacher must not change or hide any progress.
4. **Every mistake mark is stored by word ID** (`surah:ayah:word`, e.g. `1:4:2`), never by page or pixel position.
5. **A parent can listen in to any live lesson of their child**, silently (no microphone, no camera).
6. **Recordings are deleted 48 hours after the lesson.** Every recording row has an expiry time.
7. **A teacher approves every message before it goes to a parent.** Nothing is sent automatically.
8. **Quran text is never edited, re-typed or generated.** It comes only from the licensed data files in `assets/quran/`. Never use an AI model to produce Quran text, translation or word meanings.
9. **Made-up people only** in seed data, tests, screenshots and demos. No real children's names or data.

## Tech stack (summary)

- **App:** Flutter (iOS, Android, macOS, Windows), one codebase, in `app/`.
- **Backend:** Supabase (Postgres, auth, realtime, edge functions), in `supabase/`.
- **Calls:** LiveKit (audio for all, video for the teacher only).
- **State:** Riverpod. **Routing:** go_router.

Details and reasons are in `docs/05-architecture.md`.

## How to work

- **Pick one batch** from `docs/08-build-plan.md` and stay inside the folders it lists. Other agents are working in the other folders at the same time.
- **Contracts first.** Table names, column names, word IDs and realtime event names come from `docs/04` and `docs/05`. If you need to change one, edit the doc in the same change and say so clearly in your summary, because other batches depend on it.
- **Make it work before making it pretty.** A working flow with plain UI beats a polished screen that does nothing. Polish comes in the last batch.
- **Use the seed data** (`supabase/seed.sql`) for every screen. Do not hard-code people in widgets.
- **Do not add features that are not in the docs.** If something seems missing, add it to `docs/09-open-questions.md` and use the simplest default.
- **Do not add AI/LLM features.** Pattern detection and practice are plain rules (see `docs/03-features.md`). An AI coach is a later idea, not part of this build.
- **Plain language in the UI.** Short labels, large tap targets, works on a small phone. Every user-facing string goes through localisation (`app/lib/l10n/`) from the start.

## Hackathon rules that affect your work

- The code is being written at the Mosque & Madrassah Hackathon (27–29 Nov 2026). **Commit work as it is actually done.** Do not backdate, split or reorder commits to change how the history looks.
- **List every library and data source** you add in `DISCLOSURES.md` (name, licence, what it is used for).
- Use fictional or public data only.

## Definition of done for any task

- It runs on a real device or simulator from a clean checkout with the seed data.
- It follows every hard rule above.
- New strings are localised, new libraries are in `DISCLOSURES.md`.
- Your summary says what works, what does not, and what you did not test.
