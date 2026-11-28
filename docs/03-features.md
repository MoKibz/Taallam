# 03 · Features

Priority tags: **[MUST]** needed for the hackathon demo · **[SHOULD]** build if time allows · **[LATER]** after the hackathon.

## 1. Quran reader

- **[MUST] Page view that looks like the printed mushaf.** Use the King Fahd Complex (QCF) page fonts with word-by-word layout data, so each page has the same lines as the printed Madani mushaf (604 pages, 15 lines) and each word is a separate tappable widget.
- **Reading size.** Keep the original page available with centred button zoom and focal-point pinch zoom. In Flowing text, licensed Arabic words wrap right-to-left at a chosen size and retain their canonical marks, task endpoints and meanings. Each participant controls this presentation on their own device. The right page arrow advances and the left arrow goes back in every interface language.
- **[MUST] Every word has a word ID**: `surah:ayah:word` (1-based), e.g. `1:4:2`. All marks, ranges and tasks use word IDs.
- **[MUST] English translation.** A toggle shows the translation of the ayahs on the page below or beside the Arabic.
- **[MUST] Word meaning on tap.** In reading mode, a student or parent tapping a word sees its English meaning. (For the teacher in a live lesson, a tap marks a mistake instead; the meaning is on long-press.)
- **[SHOULD] IndoPak layout** (13 or 15 lines) as a per-student setting. Because marks are stored by word ID, they carry across layouts.
- **[LATER]** More translations and languages, audio recitation.

Data source: Quranic Universal Library (QUL) for layout, fonts and word-by-word data, plus one English translation with a licence that allows use in an app. **Check and record every licence in `DISCLOSURES.md`.** Never type, edit or generate Quran text, translation or word meanings.

For the demo it is enough to ship Juz 30 and Surah Al-Fatiha, as long as the loader works for any page.

## 2. Live lesson

- **[MUST] One-tap call** from teacher to student, with a ringing screen on the student's device.
- **[MUST] Media rules:** teacher publishes camera and microphone; student publishes microphone only; parent publishes nothing. Enforced by the server-issued call token, not only by the UI.
- **[MUST] Shared page:** the teacher's page turns move the student's screen.
- **[MUST] Range:** teacher sets start word and end word; both screens show them.
- **[MUST] Mistake marks**, live on both screens. Types:

| Type | Meaning |
|---|---|
| `tajweed` | A rule of recitation was broken |
| `pronunciation` | A letter or vowel was said wrongly (makhraj / harakah) |
| `forgot` | The student stopped or needed prompting (mainly hifz) |
| `wrong_word` | A different word was said, or a word was skipped |
| `stop` | Wrong place to stop or start |

- **[MUST] Lesson summary.** Open a centred dialog. Teachers can grade selected tasks, draw a practice range on the Quran, give a custom homework instruction or add a private note before ending the lesson.
- **[SHOULD] Hide text for hifz:** the teacher toggles the student's page to hidden while they recite from memory. The teacher still sees the page.
- **[SHOULD] Parent listen-in.**
- **[SHOULD] Minutes used** counted against the organisation's monthly allowance.
- **[LATER]** Recording with 48-hour deletion (see `06-safety.md`; design the table now, build it later), group lessons.

## 3. Hifz

The method is **sabak / sabqi / manzil**:

| Part | What it is | Typical size |
|---|---|---|
| **Sabak** | The new portion being memorised | A few lines to a page |
| **Sabqi** | Revision of the most recent portions | The last several sabaks |
| **Manzil** | Revision of older memorised parts | A larger rotating portion, e.g. a juz |

- **[MUST]** A task has a kind (`sabak`, `sabqi`, `manzil`, or `reading`), a word range, a due date and a status (`set`, `done`, `needs_repeat`).
- **[MUST]** The teacher sets the next sabak at wrap-up. The student sees it as today's task.
- **[SHOULD]** A hifz lesson screen with three tabs (sabak, sabqi, manzil) so the teacher can hear and grade each part in one lesson.
- **[SHOULD]** A simple "memorised so far" view per student (which surahs or pages have a sabak marked done).
- **[LATER]** Automatic suggestions for the sabqi and manzil rotation.

## 4. Student profile

Belongs to the student and follows them across teachers and organisations.

- **[MUST]** Basics: name, track, mushaf layout, parent link, current teacher.
- **[MUST]** Lesson history: every session with its range, marks and attendance.
- **[MUST]** Mistake history on the Quran: opening any page shows past marks, with repeated ones stronger in colour.
- **[MUST]** Teacher notes, each tagged `strength`, `weakness` or `general`.
- **[SHOULD]** Know / don't know list: free-form items such as a surah, a dua or a tajweed rule, each marked know or don't know.
- **[MUST]** Changing teacher keeps all of the above.

## 5. Patterns and practice (rules, no AI)

- **[MUST] Repeated word:** the same word ID marked in 2 or more sessions within the last 30 days.
- **[MUST] Repeated type:** one mistake type makes up more than half of a student's marks over their last 5 sessions (minimum 6 marks).
- **[MUST] Practice list** for each student, rebuilt after every lesson:
  1. their repeated words, each shown with its ayah;
  2. the words marked in the last lesson;
  3. their open task.
- **[MUST] Teacher home shows "Needs help"**: students ordered by number of repeated words, plus anyone with a missed lesson or a task marked `needs_repeat` twice in a row.

Two students with different marks must get visibly different practice lists. This is a hackathon judging requirement.

## 6. Register

- **[MUST]** A class register view for a date: each student present / late / absent, filled in automatically from sessions.
- **[MUST]** The teacher can change any entry. Changes are logged (who, when, from, to).
- **[SHOULD]** Mark a student absent when a scheduled lesson did not happen.

## 7. Parent updates

- A teacher can also write a manual update for an assigned pupil without a lesson. A saved draft is available for review or discard. Sending requires explicit teacher approval. The composer identifies the pupil and names the linked parents or guardians who will receive the update.
- **[MUST]** Create an empty feedback draft linked to the completed lesson. The teacher writes the message and can save it for later.
- **[MUST]** Offer English, Urdu and Arabic for teacher-authored messages. The teacher can add a simpler version in their own words.
- **[MUST]** The teacher sees the draft, can edit it, and taps Approve. Status goes `draft` → `approved` → `sent`.
- **[SHOULD]** A **simple version** toggle: shorter sentences, larger text, icons for present, mistakes and homework, for parents with low reading confidence.
- **[SHOULD]** Read-aloud of the message using the device's text-to-speech.
- For the demo, "sent" means it appears in the parent's app. Real SMS, WhatsApp or email delivery is **[LATER]**.

## 8. Finding a teacher

- Parents and pupils can browse published teacher and madrasa profiles at any enrolment status. Each profile can include its teaching approach, lesson details, a teaching video and a monthly tuition price.
- A consenting guardian can request a place for an eligible pupil. Reviews require a verified guardian and a recorded attended lesson. Providers privately see the number of distinct signed-in viewers. See the [marketplace contract](marketplace.md).
- Payments and booking time slots are outside this demo.

## 9. Languages and accessibility

- **[MUST]** All UI strings localised from the start. Ship English; add Urdu and Arabic UI if time allows. Right-to-left layouts must work.
- **[MUST]** Large tap targets, readable text sizes, good contrast, works on a small phone.
- **[SHOULD]** A text size setting.
