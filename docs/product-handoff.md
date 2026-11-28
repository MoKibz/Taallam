# Madrasa Platform · product and frontend handoff

28 November 2026. This is the shared product baseline for Fabel, backend development and the next frontend pass. The pupil is the unit of progress and enrolment. A family can use one phone for multiple roles. A teacher can teach the same pupil online or at the mosque and work from one continuous record.

## Which version contains what?

| Source | Work to carry forward | Release status |
|---|---|---|
| Main project and public Madhouse repository | Role-based Flutter app, Supabase database and functions, LiveKit calls, local review launcher, resumable signup and marketplace | Signup and marketplace migrations 0018–0019 are applied and tested locally. The documented hosted acceptance run predates these migrations. |
| Fabel’s `ui/polish` branch, reviewed through `db77933` | Inter typography, Lucide icons, shared headers and navigation, keyboard and screen-reader activation, UK dates and 24-hour time, readable ayah references, transparent word artwork, range-edge bars, clearer pupil records and parent wording. Teacher Today combines appointments and due tasks, removes a duplicate pupil and uses richer fictional fixtures. | Separate Flutter branch. Its schedule display supersedes the older review note about missing lesson times on screens it updates. Recheck against the merged seed. |
| Fabel’s `landing/page` through `741cf83` | Public-facing React landing page following Ahmed’s week, with a self-playing illustration of a shared lesson. | Separate web worktree. Its demo illustrates the experience. Real calls run in the Flutter clients. |
| `design/prototype` worktree | Editable web design reference and design notes. | Includes uncommitted work. Preserve it while integrating the Flutter shell and landing page. |

## Existing experience to preserve

| Person or area | Experience |
|---|---|
| Madrasa organiser and individual teacher | Create a provider, invite and assign staff, invite a family, manage pupils and change teachers. Madrasas vet their staff. Independent teachers can teach through direct guardian-approved invitations. |
| Teacher | Today, Students, pupil record, register and updates work at phone and desktop widths. Open a pupil, call or teach in person, select a passage, mark individual words, grade tasks, write a note and set the next task. Today surfaces pupils needing help. |
| Pupil | Open the family app or sign in on a separate device with a one-use pupil code issued by the guardian. See the current reading or memorisation task, practise repeated words, log reading and answer an incoming lesson. The finished lesson shows next steps. |
| Parent | Use shared-phone role controls, check attendance, practice and the latest approved update, listen silently to a live lesson, and stop teaching access. Full and simple message versions and device read-aloud support different reading needs. |
| Quran reader | 604 printed pages, stable surah/ayah/word identifiers and bundled English verse translations. Tap a word to mark it or open practice. When configured, Quran Foundation supplies English word glosses and verse translations through the backend. Preserve the printed page and an honest unavailable state when an online gloss cannot load. |
| Online and mosque lessons | One-to-one shared passage, live marks, reconnection and session finish. Only the teacher publishes camera video. The pupil publishes audio, the parent only receives media. In-person mode records the same learning activity without a call. No screen sharing or private teacher–child chat. |
| Progress | Pupil-owned attendance, marks, lesson history, notes, strengths and weaknesses, knowledge assessments and practice. Repetition rules surface difficult words and mistake types. Hifz covers sabak, sabqi and manzil, hide/reveal, grading and next ranges. Changing provider preserves the record and removes former teacher access. |
| Register and updates | Finishing a lesson records attendance and creates a draft. Teachers can correct attendance with an audit trail, edit the parent message, check its simplified wording and approve it. Approval makes it visible in the parent app. English fallback is available while Urdu or Arabic wording awaits fluent review. |

## New family flows for the frontend

**Parent signup.** A teacher or admin enters the pupil’s name, track, teacher and guardian email, then shares the family invitation. Opening it requires the verified matching adult account before any prefill is returned. The parent can correct the pupil name, enter their own name, optional phone and preferred language, save a partial form and come back during the seven-day invitation period. Assignment begins on final consent. Reopening or retrying a completed signup returns a success receipt without family details. The pupil device code is a separate credential.

Use `family_signup_open` with the code, or without it to resume the latest valid draft. Handle draft, none, completed and unavailable states. Send current field values and the returned version on save. If the version is stale, reopen before changing the saved form. Show consent at finish. A lost response can be retried without creating another enrolment.

**Marketplace.** Select the pupil first. A parent can create an unenrolled pupil with consent. For an eligible pupil, show published madrasa descriptions, monthly rates with currency, reviews and the option to request a place. The organisation reviews the request and assigns a teacher on acceptance. A verified guardian may review a madrasa their pupil attended. Reviews returned to browsers omit family identifiers. Individual providers remain invitation-only. Monthly listing rates describe tuition; platform subscription pricing is still undecided.

| Selected pupil | Parent experience |
|---|---|
| Unenrolled | Browse, read reviews, request a place and see request status. A sibling’s enrolment does not block this pupil. |
| Enrolled | Show the current place and a departure request. The backend blocks marketplace browsing, including direct listing/review access. |
| Leave requested | Show pending confirmation and a support route. The guardian can stop lessons immediately, ending active sessions and teacher access. That safety action alone does not open the marketplace. |
| Departure confirmed | The responsible teacher or authorised support closes the enrolment. Browsing reopens and the same pupil can join elsewhere with their history. Support credentials belong on the server. |

The integrated Flutter app now includes the replacement directory, enrolment and leave screens. Use the pupil-scoped calls in the [marketplace contract](marketplace.md). The legacy name-only join form cannot implement these rules. The [signup contract](05-architecture.md) gives the call signatures and responses.

## Frontend acceptance and release

1. Integrate the UI branch and main in a separate checkout. Reconcile seed changes, schedule queries and tests before judging visual regressions. Preserve the working landing and prototype branches.
2. Rehearse an interrupted signup on two devices, a stale draft, duplicate final submission and a reopened success link. Include a wrong-account and expired-link screen that reveals no family details.
3. Rehearse two siblings with different eligibility, request and acceptance, immediate safety stop, teacher or support confirmation, then re-enrolment with retained history.
4. Run teacher and pupil in separate tabs at desktop and phone widths. Include a silent parent, live marking, hifz hide/reveal, wrap-up, register correction and approval of an update. Use restrained motion for marks and status changes, honour reduced motion and keep the Quran page steady.
5. For judging, lead with the quicker register, then show Ahmed and Maryam receiving different practice and a parent comparing full and simple wording. Use fictional learners. Have a teacher review the learning content. The [review launcher](ui-review-setup.md) and [verification record](verification.md) distinguish tested flows from the remaining device rehearsal.

**Release boundaries.** Real billing, general public individual-teacher listings, external parent-message delivery, background push and call recording remain future work. Any enabled recording must expire after 48 hours. A scheduled lesson can be called, while a full timetable editor remains outstanding. Word-gloss availability depends on service credentials. Recheck physical-device media, Windows, production capacity and accessibility of the combined build before making release claims.

**Frontend integration update:** Fabel’s navigation and visual work now run alongside resumable parent signup, the pupil-scoped marketplace and departure screens in the local review build. The listing editor uses migration 0020. See the local review guide for tap paths and the optional review port. Keep teaching permission separate from administrative enrolment everywhere a guardian can act.

## Fabel’s latest two-tab rehearsal

On the UI branch at localhost:5181, Fabel confirmed ring, answer, shared page, a live Tajweed mark on Ahmed’s page, teacher wrap-up, draft generation and the pupil’s Finished screen. The embedded browser denied microphone access, so this run did not establish audio or video delivery. Parent listen-in was outside this run. Earlier hosted media checks used a different build.

Three items remain for the frontend pass: show readable passage labels in the mark and wrap-up sheets while retaining word IDs in storage; fix the overlap between Next task and First word ID; and investigate why Today showed Missed a lesson after the answered call before changing the attendance logic.

### Joint review notes

Fabel confirmed the branch references and agreed on the build order above. Its branch includes shell accessibility semantics; hands-on keyboard and screen-reader checks are still due. Twelve new shell strings fall back to English, and the ayah-range wording needs Urdu and Arabic review. Fabel reports 42 unit tests passed and one skipped. The UI branch changes the seed and three SQL tests, so rerun database and integration checks on the combined branch. The schedule on all three role screens is read-only. The demo appointment is deliberately seeded fifteen minutes before the current time.

The web prototype illustrates parent-to-teacher messaging, an undecided design idea. Its fictional teacher artwork differs from Amina in the app. The landing page needs a real demo destination and pilot contact before public launch. The shared review database contains Fabel’s test lessons and draft updates; reset it only when ready to start a fresh rehearsal. The port-5181 launcher is a local untracked helper.
