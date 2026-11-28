# 06 · Safety

Most users are children. These rules are part of the product, not extras. Every agent must follow them, and the demo must be able to show them.

## Rules

| # | Rule | How it is enforced |
|---|---|---|
| 1 | **The child is never on camera.** Only the teacher has video. | The call token for a student allows microphone only. The student app never asks for camera permission. |
| 2 | **No screen sharing, by anyone.** | Call tokens never allow the screen-share source. |
| 3 | **No private text chat between a teacher and a child.** | There is no chat feature. Teacher notes on a mark are visible to the parent. |
| 4 | **The invite goes to the parent, not the child.** | A student cannot be assigned to a teacher until a guardian row has `consent_at` set. |
| 5 | **A parent can listen in to any lesson of their child**, without asking. | Parent token: subscribe only. The teacher sees a small "parent listening" indicator. |
| 6 | **Everything is logged.** | Every session has start, end, teacher, range and marks. Attendance edits record who and when. |
| 7 | **Recordings are kept for 48 hours, then deleted.** | `recording_expires_at` is always set; a scheduled job deletes expired files. Only the organisation admin and the parent can play one. |
| 8 | **Teachers at a madrasa are added by the madrasa.** The madrasa is responsible for vetting its own staff. | Only an admin can add a teacher to an organisation. |
| 9 | **A teacher sees a student only while assigned to them.** | Row-level security on every student table (see `04-data-model.md`). |
| 10 | **Only collect what is needed.** | For a child: a name and track. No photo, no address, no date of birth. |

## What the consent screen tells the parent

Shown when the parent accepts the invite, in their language:

- Your child will be heard but never seen. Only the teacher is on camera.
- You can listen to any lesson at any time.
- Lessons may be recorded for safety and are deleted after 48 hours.
- You can see every mistake mark and note the teacher makes.
- You can stop lessons and remove your child at any time.

## Hackathon scope

Build rules 1, 2, 3, 4, 6, 9 and 10 for real. Build rule 5 if batch B4 reaches it. For rule 7, the columns exist and the consent text mentions it, but recording itself is built after the event; say so honestly if a judge asks.

## Not yet decided

See `09-open-questions.md`, especially: who vets **individual teachers** (there is no madrasa to do it), and whether the teacher's video is included in recordings.
