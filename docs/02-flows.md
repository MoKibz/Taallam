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
1. Teacher or admin types the child's name and the parent's phone or email, and picks the track (reading, hifz or both).
2. The app creates the student profile and sends the **parent** an invite link.
3. The parent opens the link, creates their account, and accepts. Accepting is the consent step (it states: audio-only for the child, teacher on camera, parents can listen in, recordings kept 48 hours).
4. The student signs in on their own device with a simple code shown in the parent's app.
5. The student is assigned to the teacher.

**B2. New family (online)**
1. A parent signs up and browses madrasas and individual teachers (name, country, languages, tracks offered).
2. The parent sends a join request. The madrasa admin or the teacher accepts.
3. Continue from B1 step 3.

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
5. **Parent update:** a short draft message is created in the parent's language. The teacher reads it, can edit it, and taps **Approve** to send it. Nothing is sent without approval.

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

1. An admin (or the parent, for an individual teacher) ends the current assignment and starts a new one with another teacher, in the same or a different organisation.
2. The new teacher sees the full profile: every past mark, task, note and pattern.
3. Nothing in the profile is deleted or reset. The old teacher loses access.

## H. Parent

1. Home shows the child's next lesson, attendance, time read this week, and the latest update.
2. **Listen in:** during a live lesson, tap Listen to join silently.
3. **Progress:** see marks on the Quran and the list of repeated mistakes.
4. **Messages:** teacher-approved updates in the parent's language.
