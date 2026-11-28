# 02 · Flows

The picture version is `madrasa-platform-flow.png`. This file is the detailed version.

## A. Provider joins

**Madrasa**
1. Admin signs up, enters the madrasa name and country. An organisation is created with `kind = madrasa`.
2. Admin invites teachers by name and email or phone. Each teacher accepts and is linked to the organisation.
3. Admin (or a teacher) adds pupils. See flow B.

**Individual teacher**
1. Teacher signs up and chooses "I teach on my own". An organisation is created with `kind = individual`, and the teacher is its only member and its admin.
2. Teacher adds students. See flow B.

## B. Student joins

**B1. Madrasa pupil (hybrid)**
1. A teacher or admin enters the pupil's name and track and the guardian's email, then shares the invitation link.
2. The matching verified guardian can open the link, save corrections and contact details, and resume while the invitation is valid.
3. Final consent creates the guardian link and teacher assignment together. Reopening a completed invitation as the same guardian returns only a completion receipt.
4. The guardian can issue a separate one-time code for the pupil's device.

**B2. Discover a teacher or madrasa**

1. A signed-in pupil or parent opens Marketplace from Home, including while enrolled. They can browse published profiles, watch a teaching sample and read the price and reviews.
2. A parent chooses a consenting, unenrolled pupil before requesting a place. A family with no pupil can create one with consent. A pupil account has read-only access.
3. The provider reviews the request. Acceptance assigns the teacher and keeps the pupil’s history. An existing enrolment must end before a new application for that same pupil.

## C. Live lesson

1. **Teacher taps Call** on a student. A session is created (`mode = online`).
2. **The student's device rings.** The student answers. The parent gets a "lesson started" notice with a Listen button.
3. **Call connects.** Teacher: camera and microphone on. Student: microphone only, and sees the teacher's video small in a corner. A listening parent: no microphone, no camera, sees and hears the same as the student.
4. **The shared Quran opens** on the page of the student's current task. The teacher controls which page is shown; the student's screen follows.
5. **Teacher sets the range**: taps a start word and an end word. Both screens show the start and end markers.
6. **The student reads** (reading track) **or recites from memory** (hifz track). In hifz mode the teacher can hide the text on the student's screen.
7. **The teacher marks mistakes**: taps a word, picks a type (see `03-features.md`), optionally adds a note. A red box appears on the student's screen at once. Tapping again removes it.
8. **Wrap up.** The teacher grades the task (done / needs repeat), sets the next task, and optionally adds a note.
9. **Teacher ends the call.** Go to flow D.

## D. After the lesson (automatic)

1. **Register:** the student is marked present for that session. The teacher can correct it (present / late / absent).
2. **Lesson log:** time, length, range and every mark are saved to the student's profile.
3. **Pattern check:** any word or mistake type that keeps coming back is flagged (rules in `03-features.md`).
4. **Practice:** the student's practice list is rebuilt from their own marks and their open task.
5. **Parent update:** an empty feedback draft is linked to the lesson. The teacher sees the linked guardians, writes the message, optionally saves and reopens it, and approves it for their inbox. Nothing is sent without approval.

## E. In-person lesson (the mosque days)

1. In the mosque, the teacher opens the student in the app and taps **Start in-person lesson**. A session is created (`mode = in_person`). There is no call.
2. The teacher marks the Quran on their own device while the child reads from a printed mushaf.
3. Ending the lesson runs flow D exactly as for an online lesson.

This is what makes the profile continuous across mosque days and app days.

## F. Between lessons (student)

1. The student opens the app and sees **today's task** (the sabak or reading range) and their **practice list**.
2. They read the task. The words they got wrong last time are highlighted.
3. They tap **I've read this**. The time is logged and shown to the teacher and parent.

## G. Changing teacher

1. An admin can reassign a pupil within their madrasa. To move to a different organisation, the guardian requests departure for that pupil. The responsible teacher or support confirms it. A guardian can stop lessons and teacher access immediately while departure is pending. Once departure is confirmed, the guardian can browse for that pupil and enrol them with their existing profile.
2. The new teacher sees the full profile: every past mark, task, note and pattern.
3. Nothing in the profile is deleted or reset. The old teacher loses access.

## H. Parent

1. Home shows the child's next lesson, attendance, time read this week, and the latest update.
2. **Listen in:** during a live lesson, tap Listen to join silently.
3. **Progress:** see marks on the Quran and the list of repeated mistakes.
4. **Messages:** teacher-approved updates in the parent's language.
