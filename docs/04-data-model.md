# 04 · Data model

**This file is the source of truth for table and column names.** If you change the schema, change this file in the same commit.

Database: Postgres (Supabase). All ids are `uuid` unless stated. All tables have `created_at timestamptz default now()`.

## Word IDs

A word is identified by the text `surah:ayah:word`, all 1-based, for example `2:255:4`.

- Stored as `text` in the database.
- Ranges are a pair `from_word`, `to_word`, inclusive, in reading order.
- To compare or sort, parse into three integers; do not sort as text.
- The app's Quran data provides, for each word ID: its page, line and position in each layout, its glyph, and its English meaning.

## Tables

### organisations
A madrasa, or an individual teacher treated as an organisation of one.

| Column | Type | Notes |
|---|---|---|
| id | uuid pk | |
| name | text | |
| kind | text | `madrasa` or `individual` |
| country | text | ISO code, e.g. `GB` |
| languages | text[] | Languages lessons are offered in |
| tracks | text[] | Any of `reading`, `hifz` |
| plan | text | `free` or `paid` |
| minutes_per_month | int | Call allowance. Free default: 180 |
| seats | int | Student limit. Free default: 5 |

### profiles
One row per signed-in person. `id` equals the Supabase auth user id.

| Column | Type | Notes |
|---|---|---|
| id | uuid pk | = auth.users.id |
| full_name | text | |
| role | text | `admin`, `teacher`, `student`, `parent` |
| language | text | UI and message language, e.g. `en`, `ur`, `ar` |
| org_id | uuid null | For admins and teachers |

### students
The student profile. **Everything about progress hangs off this row, not off a teacher.**

| Column | Type | Notes |
|---|---|---|
| id | uuid pk | |
| picture | text | Pupil-selected icon. One of car (default), rocket, kite, boat, ball, plane or bike. Only the pupil can change it. |
| profile_id | uuid null | The student's own login, once they have one |
| full_name | text | |
| track | text | `reading`, `hifz` or `both` |
| mushaf_layout | text | `madani15` (default), `indopak15`, `indopak13` |
| home_org_id | uuid null | The madrasa they attend in person, if any |

### guardians
| Column | Type | Notes |
|---|---|---|
| student_id | uuid fk | |
| parent_id | uuid fk profiles | |
| consent_at | timestamptz null | Set when the parent accepts the invite |

### assignments
Which teacher currently teaches which student. Changing teacher = close one row, open another.

| Column | Type | Notes |
|---|---|---|
| id | uuid pk | |
| student_id | uuid fk | |
| teacher_id | uuid fk profiles | |
| org_id | uuid fk | |
| started_at | timestamptz | |
| ended_at | timestamptz null | Null means active |

### sessions
One lesson, online or in person.

| Column | Type | Notes |
|---|---|---|
| id | uuid pk | |
| student_id | uuid fk | |
| teacher_id | uuid fk profiles | |
| org_id | uuid fk | |
| mode | text | `online` or `in_person` |
| track | text | `reading` or `hifz` |
| started_at | timestamptz | |
| ended_at | timestamptz null | |
| from_word | text null | Range start |
| to_word | text null | Range end |
| attendance | text | `present`, `late`, `absent`. Default `present` when the student joins |
| attendance_edited_by | uuid null | Set when a teacher corrects it |
| attendance_edited_at | timestamptz null | |
| recording_path | text null | |
| recording_expires_at | timestamptz null | Always `ended_at + 48 hours` when a recording exists |

Minutes used by an organisation in a month = sum of `ended_at - started_at` over its `online` sessions.

### marks
One mistake on one word.

| Column | Type | Notes |
|---|---|---|
| id | uuid pk | Generated on the teacher's device so it can be sent in realtime first |
| student_id | uuid fk | **The owner.** Marks follow the student. |
| session_id | uuid fk | |
| word_id | text | `surah:ayah:word` |
| type | text | `tajweed`, `pronunciation`, `forgot`, `wrong_word`, `stop` |
| note | text null | |
| created_by | uuid fk profiles | The teacher |

Index on `(student_id, word_id)` and `(session_id)`.

### tasks
Work set for a student: a reading range, or a hifz part.

| Column | Type | Notes |
|---|---|---|
| id | uuid pk | |
| student_id | uuid fk | |
| kind | text | `reading`, `sabak`, `sabqi`, `manzil` |
| from_word | text | |
| to_word | text | |
| due_date | date null | |
| status | text | `set`, `done`, `needs_repeat` |
| set_by | uuid fk profiles | |
| set_in_session | uuid null fk sessions | |
| graded_in_session | uuid null fk sessions | |
| self_read_at | timestamptz null | When the student tapped "I've read this" |

### notes
| Column | Type | Notes |
|---|---|---|
| id | uuid pk | |
| student_id | uuid fk | |
| author_id | uuid fk profiles | |
| kind | text | `strength`, `weakness`, `general` |
| body | text | |

### know_items
| Column | Type | Notes |
|---|---|---|
| id | uuid pk | |
| student_id | uuid fk | |
| label | text | e.g. "Surah Al-Mulk", "Dua before eating", "Ikhfa rule" |
| status | text | `know` or `dont_know` |

### parent_messages
| Column | Type | Notes |
|---|---|---|
| id | uuid pk | |
| student_id | uuid fk | |
| session_id | uuid fk | Lesson that generated the update. |
| language | text | |
| body | text | The full version |
| body_simple | text null | The simple-reading version |
| author_id | uuid fk profiles | Teacher who owns this lesson draft and wrote its saved wording. |
| content_origin | text | `teacher` or `legacy_generated`; recognised old templates stay stored but are hidden from the composer. |
| status | text | `draft`, `approved`, `sent` |
| approved_by | uuid null fk profiles | |
| sent_at | timestamptz null | |

### manual_parent_messages
Teacher-written parent updates are kept in a separate table so existing clients can continue to read `parent_messages` with its non-null lesson link.

| Column | Type | Notes |
|---|---|---|
| id | uuid pk | Client-generated stable ID for idempotent saves |
| student_id | uuid fk | The pupil owns the update |
| session_id | uuid null | Always null; present for the common parent-message reader model |
| author_id | uuid fk profiles | Authenticated teacher who created the draft |
| language | text | Actual wording locale (`en`, `ur`, `ar`) |
| requested_language | text | First consenting guardian's language |
| body | text | Full parent-facing wording |
| body_simple | text null | Optional simple-reading wording |
| status | text | `draft`, `approved`, `sent` |
| approved_by | uuid null fk profiles | Teacher who explicitly approved and sent |
| sent_at | timestamptz null | |
| created_at | timestamptz | |

### join_requests (SHOULD)
| Column | Type | Notes |
|---|---|---|
| id | uuid pk | |
| parent_id | uuid fk profiles | |
| org_id | uuid fk | |
| student_name | text | |
| status | text | `pending`, `accepted`, `declined` |

## Access rules (row-level security)

Write these as Postgres RLS policies. In plain words:

- **Teacher:** can read and write a student's data only while they have an active assignment for that student.
- **Admin:** can read everything for students with an active assignment in their organisation.
- **Parent:** can read their own children's data (via `guardians`), and only `parent_messages` or `manual_parent_messages` with status `sent`. A newly linked consenting guardian can read sent history for that pupil. Cannot write marks, tasks or notes.
- **Manual parent updates:** the authoring teacher can read their own drafts while assigned; an organisation admin can read records for assigned pupils; guardians can read sent rows only. Other teachers cannot read another teacher's manual drafts.
- **Student:** can read their own profile, marks, tasks and sessions (needed for calls and practice). Can set `self_read_at` on their own tasks. Teacher notes, knowledge assessments and attendance edit logs are visible to authorised adults only.
- Nobody outside these can read a student's data. Past teachers lose access when their assignment ends.

## Seed data (made-up)

`supabase/seed.sql` must create at least:

- **Organisations:** "Al-Noor Madrasa" (madrasa, GB) and "Ustadh Bilal" (individual, GB).
- **Teachers:** Ustadha Amina and Ustadh Yusuf at Al-Noor; Ustadh Bilal.
- **Students of Ustadha Amina:**
  - **Ahmed**, reading track, with past marks that are mostly `tajweed`, including one word marked in three sessions.
  - **Maryam**, hifz track, with past marks that are mostly `forgot`, on different ayahs from Ahmed's.
  - **Zayd**, reading track, clean record (so "Needs help" has contrast).
- **Parents:** one per student. Ahmed's parent has language `ur`; Maryam's has `ar`; Zayd's has `en`.
- At least 4 past sessions each for Ahmed and Maryam, spread over the last 3 weeks, mixing `online` and `in_person`.
- One open task per student.

All names are fictional. Do not use real people.

## Working foundation additions

Sessions persist `current_page` (integer, initially 1), `text_hidden` (boolean, initially false) and `joined_at` (nullable timestamp). Attendance is initially unknown for a ringing call. An in-person session starts present. The append-only `attendance_edits` table stores id, session_id, student_id, edited_by, previous, replacement and created_at. The student uses the narrowly scoped `mark_task_read(task_id)` operation to timestamp their own task.

Single-use invitations are held in private.invites. Store only token digests. A seven-day staff or family invite is bound to the recipient’s verified email. Accepting a family invite creates the guardian consent and teacher assignment together. A consenting parent can issue a ten-minute pupil device code. The child-login function redeems it once for the pupil’s own session.

A teacher writes parent feedback in their own words. `end_lesson` creates a blank lesson-linked draft; it inserts no suggested prose. `save_parent_update_draft(p_message, p_language, p_body, p_simple)` saves teacher-authored wording without sending it. `send_parent_update` is the explicit approval and delivery action; it requires non-empty wording and at least one currently linked guardian with consent. The family sees only sent rows, and students cannot read either parent-message table. A simple-reading version is optional. Language confirmation applies when the teacher writes in Urdu or Arabic; no machine translation is generated.

Private reading_clock and reading_days record a pupil’s foreground reader time, keyed by student_id. weekly_read_seconds returns the last seven calendar days to an authorised viewer. Opening a second reader replaces the active timer for that pupil.

The security-invoker views repeated_words, repeated_types and needs_help derive practice and prioritisation. correct_attendance preserves each transition in attendance_edits. change_teacher closes the old assignment and opens the new one atomically. end_lesson locks the session, grades the tasks, writes the next work, saves the note and creates one message draft. A retry returns the completed session.

`parent_messages.requested_language` records the first consenting guardian’s language preference. The `language` column identifies the actual teacher-authored wording. Existing recognised generated drafts are retained for history but hidden until the teacher replaces them with their own text.

Each teacher–student pair may have one open session per lesson mode. The client can resume that session after a retry. The Realtime publication includes `sessions`, `parent_messages` and `tasks`. An invalid, expired or already used staff/family invitation produces the same application error. The private invitation store is never returned to an app.

A consenting guardian can call `stop_teaching_assignment(p_assignment)` with no replacement. It ends open lessons for that teacher and pupil, closes the assignment, and preserves the pupil’s record. New lessons take a lock on the active assignment. A later `accept_transfer_invite` can set `p_previous` to null when the pupil has no teacher.

An online session changing from an open lesson to an ended lesson inserts a durable row in `private.media_closures` in the same transaction. Only the service role can reserve or finish a room opening, claim pending closures, or acknowledge a confirmed deletion. Short-lived rows in `private.media_openers` let a closing worker wait for an in-flight creation or recover after an interrupted request. Ending an assignment must first end its active sessions in the same transaction. Assignment closure is serialized with session creation and rejected while an open session remains.


### scheduled_lessons

A scheduled appointment is separate from a live session. It has `id`, `student_id`, `teacher_id`, `org_id`, `scheduled_at`, nullable `session_id` and `created_at`. Student access follows the same current assignment and family rules as other pupil records. When the assigned teacher starts an online lesson, the database links the earliest unlinked appointment for that teacher and pupil that is due today; otherwise the call proceeds normally. Creating an appointment does not start a call or ring the pupil. The current app does not yet offer appointment management or display.

### Verified family signup drafts

A teacher's existing family invitation identifies the proposed pupil and track. Opening it with the recipient's verified account creates a row in `private.family_signup_drafts`. The draft belongs to that account and invitation digest. It holds the editable pupil name, guardian name, optional phone, preferred language and edit version. Drafts create no guardian, consent or assignment. A guardian can resume their last unexpired draft without re-entering the link.

Finishing updates the invited pupil in place and records the guardian profile, consent and assignment in one transaction. The optional phone is stored in `private.guardian_contacts`, keyed by the parent profile. Public profile and directory reads do not expose it. Consuming an invitation removes all its drafts. A completed family invitation keeps the verified account ID and opaque draft ID as a receipt; authorized replay returns only completion status. A transfer has no signup receipt. Invitations consumed before this migration still return the existing unavailable result.

Enrolments track the pupil's relationship with an organisation separately from permission to teach. See the [marketplace data and access contract](marketplace.md) for eligibility, reviews and departure records. Cross-organisation transfers require a confirmed departure.

### iPhone pupil call alerts

Migration 0021 binds an Apple notification address in `private.call_alert_devices` to one pupil, its authenticated login session and the APNs environment. Ending the login removes its registrations. `private.call_alert_deliveries` records leases and acknowledgements per online lesson and device. Addresses and delivery state are private. Only the sender can claim or finish deliveries.

A pupil or consenting guardian can save the pupil’s preferred edition using `set_pupil_reading_edition(p_student, p_layout)`. Each session stores its own `mushaf_layout` with its `current_page`. Madani pages run from 1 to 604 and the 15-line IndoPak edition from 1 to 610. Choosing an edition affects future lessons. Existing sessions retain their printed pagination and all editions share the same word IDs.

### Lesson annotation groups

Each mark still belongs to a pupil, lesson and canonical word. A multi-word annotation shares one UUID in `marks.annotation_id` and numbers its rows from zero with `annotation_word_index`. Later annotations may cover the same words. Rows from older clients have a null group and display as individual corrections. `created_at` orders newly saved actions. Each group insert and each group undo is one database statement subject to the existing lesson access policies.

### Homework instructions and private wrap-up notes

A finished lesson can store a pupil-facing `sessions.homework_instruction` of up to 2,000 characters independently of any word-range task. `homework_completed_at` records the pupil’s acknowledgement. Home shows the latest instruction until the pupil completes it or a later instruction replaces it. Earlier instructions stay in lesson history. Wrap-up notes use `notes.teacher_only` and are visible solely to the author while assigned to the pupil. Existing shared notes keep their original access.

### Provider profiles

Each marketplace provider uses its existing organisation ID, for both madrasas and individual teachers. The monthly price remains an integer in the currency's minor units. A listing also holds lesson details, qualifications and an optional teaching video. Video sources support a direct HTTPS file or the bundled fictional examples `demo:reading` and `demo:revision`.

`private.provider_approvals` binds an individual teacher and their exact approved qualification wording to their organisation. Editing that wording requires a new check before publication. `private.provider_profile_views` records one entry per viewer and organisation. The editor receives only an aggregate count.

Browsing is independent of enrolment. A signed-in parent or pupil can see published profiles and anonymised parent reviews. A pupil cannot request a place. A parent must have consent for the selected pupil, and that pupil must have no open enrolment or active assignment. Repeating the same pending request returns its existing ID. The same identity and history continue through acceptance and departure.

Providers can add an HTTPS profile photo or school logo. A madrasa can add up to ten named programmes with their own monthly price, description and display order. Each programme has a stable UUID belonging to a single organisation. Removal retires the programme from browsing. Requests keep a snapshot of the selected programme title, monthly rate and currency, including the base rate if the family chose the main offer. Requests made before price snapshots have null price fields.
