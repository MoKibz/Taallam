# Passage learning map (future planning)

**Status: planning only.** This document maps canonical Quran passage references to optional, child-facing learning notes in a family's language. It adds no app behavior, database contract, Quran content, translation, meaning, or AI feature. The name “Luna” is a working label for this future experience, not an AI capability.

## Scope and identifiers

Use canonical surah and ayah numbers as the source of identity. A passage ID is `surah:from-ayah-to-ayah`, inclusive; it is independent of page layout, teacher, and locale. Word-level lesson/task ranges remain the existing `surah:ayah:word` IDs in `docs/04-data-model.md`.

Initial editorial coverage is deliberately small and explicit:

| Passage ID | Canonical reference | Initial coverage intent |
|---|---|---|
| `1:1-7` | Al-Fatiha, ayahs 1–7 | One complete short passage |
| `112:1-4` | Al-Ikhlas, ayahs 1–4 | One complete short passage |
| `114:1-6` | An-Nas, ayahs 1–6 | One complete short passage |

These are mapping examples, not a claim that any learning content is ready. Later coverage should be added passage by passage, with a reviewed record for each supported locale. Do not infer coverage from a page number, an arbitrary word selection, or a teacher's mark.

## Completion and display workflow

1. A teacher sets a task using its existing word range. The app can associate that range with a passage ID only when it exactly covers the passage's complete ayah range, using the licensed Quran data's canonical word ordering.
2. After the teacher grades the task `done`, the passage is eligible for a learning note. `needs_repeat`, a partial range, an ungraded task, or a student self-read does not count as completion.
3. Show a note only when a published record exists for the guardian-selected language and that record has source, licence, and reviewer metadata. Otherwise show no passage note; do not silently translate or generate a fallback.
4. A fluent, authorised teacher/editor reviews the exact locale wording and approves it before publication. The teacher may correct the completion association if the task range was set incorrectly. The workflow must not send a parent message automatically; parent messages continue to require teacher approval under the existing product contract.
5. Keep the learning record keyed to `student_id` and passage ID so it follows the student across teachers. This document proposes no schema migration; implementation requires a separate reviewed contract change.

The first release should be read-only notes attached to the just-completed passage. Do not add quizzes, scores, generated practice, messaging, or adaptive/AI recommendations under this plan.

## Source, licence, and locale requirements

- Quran text, translation, transliteration, word meanings, and recitation rules are outside this content map. Continue to load Quran text only from the licensed files in `assets/quran/`; never copy it into editorial records.
- Learning notes must come from a named, human-authored source with documented permission for the intended in-app use. Record source title/owner, stable source URL or citation, licence name/version, attribution text, permitted adaptations/localisation, and access date. If these are unknown, keep the content fields empty and do not publish.
- Each locale is a separate editorial record. Use BCP 47 locale tags (for example `en`, `ur`, `ar`); do not machine-translate. A fluent reviewer must attest to the wording and cultural suitability for children. An English record does not stand in for Urdu or Arabic.
- Keep source wording and the approved child-facing wording distinguishable in editorial history. Any edit or translation invalidates prior approval until reviewed again.

## Editorial record examples (content intentionally empty)

These records are documentation examples only. Empty fields mean no licensed, teacher-approved source has been supplied; they must not be rendered to users.

```yaml
- passage_id: "1:1-7"
  locale: "en"
  content: ""
  source_title: ""
  source_owner: ""
  source_url_or_citation: ""
  licence: ""
  attribution: ""
  adaptation_permission: ""
  reviewer_name_or_role: ""
  reviewer_language_competence: ""
  reviewed_at: null
  status: "unreviewed"

- passage_id: "112:1-4"
  locale: "ur"
  content: ""
  source_title: ""
  source_owner: ""
  source_url_or_citation: ""
  licence: ""
  attribution: ""
  adaptation_permission: ""
  reviewer_name_or_role: ""
  reviewer_language_competence: ""
  reviewed_at: null
  status: "unreviewed"

- passage_id: "114:1-6"
  locale: "ar"
  content: ""
  source_title: ""
  source_owner: ""
  source_url_or_citation: ""
  licence: ""
  attribution: ""
  adaptation_permission: ""
  reviewer_name_or_role: ""
  reviewer_language_competence: ""
  reviewed_at: null
  status: "unreviewed"
```

## Safeguards

- No generated Quran text, translation, meanings, theological claims, or learning notes. No LLM or AI runtime/editor workflow.
- Do not store child-specific sensitive details in notes or editorial records. Use made-up data in any future examples and demos.
- Do not show an unlicensed, unreviewed, or locale-mismatched record. Missing content is a normal empty state.
- Passage association must be derived from canonical ayah/word data, never visual position. Existing mistake marks remain word-ID-based.
- Preserve student ownership and existing guardian/teacher access rules. A teacher change must not erase a student's completion history.
- Before implementation, resolve storage, access control, audit history, and display placement in the relevant architecture/data docs; disclose every added source in `DISCLOSURES.md`.
