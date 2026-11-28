# 05 · Architecture

**This file is the source of truth for the tech stack, folder layout and realtime contract.**

## Stack

| Layer | Choice | Why |
|---|---|---|
| App | **Flutter** (stable channel) | One codebase for iOS, Android, macOS, Windows. Native quality, which the team wants over a web app. |
| State | **Riverpod** | Simple, testable, no boilerplate generators needed |
| Routing | **go_router** | Role-based redirects are easy |
| Backend | **Supabase**: Postgres, Auth, Realtime, Edge Functions | Gives a database, logins, live sync and access rules without writing a server. The invited demo runs on OVH. |
| Calls | **LiveKit** (`livekit_client` for Flutter) | Reliable WebRTC, per-person publish permissions, can be self-hosted, supports recording later |
| Quran data | Bundled Madani printed page images, licensed word positions and unchanged ClearQuran English verse translations | Works offline, loads fast |

The invited hackathon demo runs Supabase and LiveKit in a dedicated project on OVH. Local development uses the Supabase CLI and a separate LiveKit server.

## Folder layout

```
madrasa-platform/
  AGENTS.md  CLAUDE.md  README.md  DISCLOSURES.md
  docs/
  app/                         Flutter project
    lib/
      main.dart
      core/                    theme, router, supabase client, shared widgets
      l10n/                    localisation files (en, ur, ar)
      models/                  plain Dart classes matching docs/04
      data/                    repositories (one per table group)
      quran/                   data loading + page renderer          [batch B1]
      lesson/                  call, realtime, marking UI            [batch B2]
      profile/                 student profile, patterns, practice   [batch B3]
      register/                register + teacher home               [batch B3]
      parent/                  parent home, listen-in, messages      [batch B4]
      hifz/                    hifz tasks and lesson tabs            [batch B5]
      auth/                    sign-in, role switch, invites         [batch B0]
    assets/quran/              fonts, layout, translation, meanings  [batch B1]
  supabase/
    migrations/                SQL schema + RLS                      [batch B0]
    seed.sql                   made-up data                          [batch B0]
    functions/
      livekit-token/           issues call tokens                    [batch B2]
      end-session/             runs the after-lesson steps           [batch B3]
```

Each batch owns its folders. Shared code goes in `core/`, `models/` and `data/`, which batch B0 creates; later batches may add to them but should not rewrite them.

## The Quran renderer (B1)

- Input: a page number and a layout. Output: a widget with one tappable child per word.
- Public interface other batches rely on:

```dart
QuranPage(
  page: 1,
  layout: MushafLayout.madani15,
  highlights: Map<String, WordHighlight>,   // wordId -> start | end | mistake | repeated
  hidden: false,                            // hifz: hide the text
  onWordTap: (String wordId) {},
  onWordLongPress: (String wordId) {},
)

QuranData.pageOf(String wordId, MushafLayout layout) -> int
QuranData.meaningOf(String wordId) -> String
QuranData.translationOf(int surah, int ayah) -> String
QuranData.wordsInRange(String from, String to) -> List<String>
```

- Load each printed page and its word-position file on demand.
- The renderer knows nothing about lessons, calls or the database.

## Calls (B2)

- Room name: `lesson-{session_id}`.
- The app never holds the LiveKit secret. It asks the `livekit-token` edge function, which checks who the caller is and returns a token with these grants:

| Role | canPublish | Publish sources | canSubscribe |
|---|---|---|---|
| Teacher (assigned to this student) | yes | camera, microphone | yes |
| Student (this session's student) | yes | **microphone only** | yes |
| Parent (guardian of this student) | **no** | none | yes |
| Anyone else | token refused | | |

- The student app does not request camera permission at all. Do not add a camera toggle for students.
- Ringing: when a session row is created with `mode = online`, the student device shows the incoming call screen. A realtime subscription and foreground reconciliation ring in the app. A provisioned iPhone pupil build can additionally receive an audible system alert when backgrounded or locked. See [iPhone call alert setup](iphone-call-alerts.md).

## Realtime contract (B2)

Live lesson state is sent over a **Supabase Realtime broadcast channel** named `lesson:{session_id}`. Only the teacher sends; the student and parent listen. Marks are also written to the `marks` table so they survive a dropped connection.

| Event | Payload | Meaning |
|---|---|---|
| `page.goto` | `{ "page": 582 }` | Show this page |
| `range.set` | `{ "from_word": "90:1:1", "to_word": "90:10:4" }` | Start and end markers |
| `mark.add` | `{ "id": "<uuid>", "word_id": "90:4:3", "type": "pronunciation", "note": null }` | Show a translucent correction |
| `mark.remove` | `{ "id": "<uuid>" }` | Remove it |
| `text.hidden` | `{ "hidden": true }` | Hifz: hide or show the student's text |
| `session.end` | `{}` | Lesson is over; close the call screen |

Rules:
- Commit word marks and other reader changes before broadcasting them. A selected phrase inserts all of its word marks together and then sends the existing per-word events. For session.end, broadcast before closing the private channel and verify the persisted end time on receipt.
- When a student or parent joins late or reconnects, load the current state from the tables (`sessions.from_word`, `sessions.to_word`, `marks` for the session), then listen for events.
- Events must be safe to receive twice (use the mark `id`).

## After-lesson function (B3)

`end-session` edge function, called when the teacher ends a lesson:

1. Set `sessions.ended_at`; keep attendance `present` if the student joined.
2. Update the graded task and insert the next task.
3. Work out repeated words and repeated types (rules in `docs/03-features.md` §5).
4. Create a blank `parent_messages` row with status `draft`. The teacher writes any family feedback; no template text is prefilled.

Practice lists and "Needs help" are computed from the tables when read (a SQL view is fine); do not store them.

## Teacher-authored parent feedback

Lesson and manual feedback begin blank. The teacher chooses a language and writes the message. The optional simple-reading field is teacher-written too. Urdu or Arabic requires an explicit check that the teacher wrote and checked the message in that language; one authored version is enough. No template, generated prose, translation or AI text enters an outgoing draft. Recognised legacy generated drafts remain stored, but the composer displays them as blank until the teacher writes replacement wording.

`save_parent_update_draft(p_message, p_language, p_body, p_simple)` saves lesson feedback as a draft for the original teacher while the assignment is active. `send_parent_update` only sends an authored draft after explicit teacher approval and requires at least one linked guardian with consent. The UI names the pupil and linked guardian(s); sent rows are readable only by currently linked guardians and authorised staff. Students have no read access to either parent-message table.

## Manual parent updates

Manual updates live in `manual_parent_messages`, separate from lesson-generated `parent_messages` so released clients retain the non-null lesson link they expect. The common reader shape includes `session_id = null` for manual rows. Every manual row records `author_id`; a save binds authorship to the authenticated teacher, and retries reuse the same message UUID. A transaction advisory lock serializes concurrent first saves for the same UUID before the row exists.

| RPC | Request and result |
|---|---|
| `save_manual_parent_update(p_message uuid, p_student uuid, p_language text, p_body text, p_simple text)` | Teacher-only. Requires an active assignment to the pupil and a supported locale (`en`, `ur`, `ar`). Creates or updates that teacher's own unsent manual draft and returns the same `p_message` UUID. It cannot change the pupil, author, session linkage, or status. |
| `discard_parent_update(p_message uuid)` | Teacher-only. Deletes only the caller's own manual draft while they remain assigned to the pupil. Lesson drafts and approved/sent rows cannot be discarded. |

`send_parent_update` is the explicit approve-and-send action for both tables. It accepts only an unsent draft authored by the calling teacher while that teacher has an active assignment; it rejects already-sent rows and drafts owned by a prior teacher. Sending requires a currently linked guardian with consent. Teachers can read their own drafts; current providers can read sent history, and linked guardians can read sent rows only. Students cannot read either table. An organisation admin retains administrative visibility. Both message tables publish realtime changes.

## Environments and secrets

- Supabase URL and anon key go in `app/.env` (not committed). Commit `app/.env.example`.
- LiveKit key and secret are set only as edge function secrets. Never in the app, never committed.

## What is deliberately left out of the hackathon build

Payments and plans enforcement, Android FCM and iOS CallKit, call recording, SMS/WhatsApp delivery, the public teacher directory beyond a simple list, AI features. Design nothing that blocks them, but do not build them.

The Mac and Family apps share a Flutter project. Use the Mac teacher entry point and the mobile family entry point. Both connect to the same Supabase project. The local demo uses an isolated Supabase stack. The app reads its public connection settings at build time using `--dart-define-from-file=.env`. Never include administrative keys in this file.

### Licensed printed-page edition

The renderer may use the King Fahd Complex vector edition and its attributed word geometry in place of QCF font files. Keep the public QuranPage input, stable word IDs, offline page loading and exact page artwork. Load the asset index with `await QuranData.load()` before the synchronous lookups. An English verse translation is separate from a word meaning. Display an unavailable state for missing licensed meanings.

Live lesson broadcasts use private channels with server policies. Only the session teacher with a current assignment may broadcast or mark. The pupil calls `join_lesson(p_session)` on answer to record presence. Parent listeners never affect pupil attendance.

### Hosted demo entry points

The invited demo serves the Flutter app at `/app/`. The view query chooses `teacher` or `family`. The same origin exposes Supabase at `/api` and LiveKit signaling at `/call`. An invitation cookie guards all three routes, including WebSocket upgrades. Native demo builds exchange the invitation over HTTPS before opening Supabase. Each user then signs into their own role. The hosted demo accepts the pre-created fictional accounts. Local development also supports signup for onboarding tests.

The `end-session` function forwards the caller’s identity to the transactional `end_lesson` RPC. `livekit-token` takes a session ID and derives media privileges from the current assignment and family relationship. `child-login` exchanges a parent's one-use device code for a child’s auth verification token.

The call server requires explicit room creation. After validating the caller, the token function reserves the live session while opening its room. Ending an online session queues a server-side room close in the same database transaction. A dedicated worker retries closure every two seconds, including after a guardian withdraws the teaching assignment. The worker’s management credentials stay on the server.

LiveKit runs with automatic room creation disabled. After verifying the caller, `livekit-token` reserves the open session, creates the room with an internal service credential, and confirms the lesson is still open before returning the participant ticket. The app receives only its role-specific participant grant. Ending an online lesson queues room deletion even when the database RPC is called directly. The end-session function attempts immediate deletion. A separate worker checks every two seconds for pending or abandoned closures and treats an already missing room as closed. The server disconnects participants when it deletes the room.

Child device-code redemption uses a service-only, 60-second reservation. The function creates or finds the pupil's Auth identity and prepares a sign-in link before atomically consuming the code. Failed attempts release the reservation; an abandoned reservation expires. A code remains one-use and its original ten-minute expiry still applies. A lost response after consumption may require the parent to issue a new code. Deploy the function and migration together; the old consume-first RPC is disabled by the migration. Public deployments also need a trusted-ingress request rate limit for the unauthenticated child-login endpoint.

The reader requests online word meanings and English verse translations through the quran-page function. Only the printed page number is sent upstream. The locally licensed printed pages and word IDs remain the basis for marking. If an online page is incomplete or unavailable, its English verse panel uses the bundled translation. The hosted worker requires production QF_CLIENT_ID and QF_CLIENT_SECRET in its private environment. QF_SCOPE can override the granular content scopes for older clients. On an existing stack, add these variables to the functions service environment and recreate that service after installing the function. Never include them in Flutter build settings.

### Family signup RPCs

The family signup endpoints require an authenticated, confirmed email matching the invitation. A new adult account or an existing parent may use them. Teachers continue to create links through `invite_pupil`. No signup data is placed in the link.

| RPC | Request and result |
|---|---|
| `family_signup_open(p_code text default null)` | A valid family code opens or resumes that account's draft. Omitting the code resumes the most recently edited unexpired draft, or returns `{"status":"none"}`. |
| `family_signup_save(p_draft uuid, p_version integer, p_student_name text, p_guardian_name text, p_guardian_phone text, p_language text)` | Saves the full current form, including incomplete fields, and returns the new version. Blank fields clear the corresponding value. |
| `family_signup_finish(p_draft uuid, p_version integer, p_consent boolean)` | Requires the latest version, both names, supported language and explicit consent. Atomically enrolls the family. Returns `{"status":"completed"}`. |

A draft response contains `status: draft`, `draft_id`, `version`, `student_name`, the teacher's `track`, `guardian_name`, `guardian_phone` and `language`. The client saves final edits before finishing. A stale version raises `Draft changed; reopen it`. An unknown, expired, transferred or unauthorized invitation raises `Invitation unavailable`. The same verified account can reopen a successfully completed link or retry a completed draft and receives only the completion status. Legacy staff/family acceptance and transfer RPCs retain their existing signatures and single-use behavior.

The [marketplace backend contract](marketplace.md) defines the pupil-scoped listing, join and leave calls. Clients should use those calls for discovery and enrolment. Support confirmation runs on a trusted server.

Lesson annotation broadcasts keep the existing per-word add/remove event names so older clients can follow a lesson. Current add payloads also include `annotation_id` and `annotation_word_index`. The database commits the full set before the teacher broadcasts. After reconnect the client reconstructs each annotation from the stored rows, including multiple annotations on one word.

Updated wrap-up clients include `homework_instruction` (text or null) in the authenticated end-session request. The edge function calls `end_lesson_with_homework`, which locks the lesson, runs existing grading and closure, and stores the instruction and private teaching note in one transaction. Retrying a completed lesson leaves its original entries intact. Clients omitting the field retain the legacy RPC. Only the pupil can call `complete_lesson_homework(p_session)`.

### Managing provider profiles

`my_provider_profile()` returns one editable profile with publishing status, verification and unique view count, including defaults for a new profile. Madrasa admins and individual providers can use it. `save_provider_profile(p_description,p_rate_minor,p_currency,p_lesson_details,p_qualifications,p_video_url,p_published)` saves or publishes that profile using the caller's organisation. Only a service-role operator can call `set_individual_provider_approval(p_org,p_teacher,p_qualifications,p_approved)` after checking the named teacher's qualifications. Revocation unpublishes the profile.

`browse_provider_profiles()` lists both provider types for a signed-in pupil or parent, including families already enrolled. It requires no pupil ID. `provider_profile_reviews(p_org)` returns only rating, body and creation time. Opening the detail page calls `record_provider_view(p_org)`, which counts an account once per provider. Staff access their own editor separately. Legacy school browsing RPCs share the family audience.

`request_marketplace_join(p_student,p_org)` remains a guardian action and requires an available pupil. Staff continue to use `review_marketplace_request`; acceptance rechecks publication, consent, pupil availability and the approved individual teacher before creating the assignment. The stop and confirmed-departure procedures remain available.

Editor and browse responses also return `photo_url` and a `programmes` array. `save_provider_profile_v2` adds `p_photo_url` and `p_programmes` to the existing save parameters, storing the entire draft atomically. Programme objects contain `id`, `title`, `lesson_details`, `rate_minor` and `currency`. Sending the same IDs preserves programme identity on retry. The older save leaves both the photo and programmes intact. A parent chooses the base listing with `request_marketplace_join` or an alternative with `request_marketplace_programme(p_student,p_org,p_programme)`. Parent and staff request lists include `programme_title`, `rate_minor` and `currency` as captured on submission.
