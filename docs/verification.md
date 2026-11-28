# Demonstration verification
**Madrasa Platform · 28 November 2026 · fictional accounts and records**

## Prototype redesign

The teacher workspace passed native macOS checks at 390 and 1280 logical pixels. The checks covered navigation, student records, search, the reader and the editable register. All ten local accounts completed their redesigned sign-in journeys. The invited macOS teacher also signed in to OVH, opened all three pupils and received a database replication acknowledgement.

Two independent Chrome clients ran an online lesson with synthetic media. The teacher marked a word using the keyboard, changed pages, opened Updates and muted the outgoing microphone from the bubble. Starting a call from a different pupil’s record restored the same session, range, marks and WebRTC publisher. The test then resized to phone width, minimised, restored and finished the same lesson. The pupil saw **Finished** and the database held the end time.

The iOS simulator ran through the lesson, teacher video, hifz hide and reveal, practice for two different pupils, attendance correction and teacher-approved parent updates. A marked word was visible in 90 ms in the recorded run. The recording is silent. A separate browser run tested audio transport. Physical-device capture and latency remain unverified. [Simulator recording](../outputs/Madrasa-simulator-demo.mp4)

The release passed static analysis and all 26 Flutter tests from a clean checkout. The invitation-protected public site served the redesigned teacher, student and guardian screens. A public-address lesson carried teacher audio and video and pupil audio between two browsers with synthetic devices. The pupil requested microphone access only, and the database recorded the lesson end.

The delivered Apple Silicon app passed strict signature verification and launched. The iOS simulator build installed and opened the invitation. The signed Android APK passed pupil and guardian sign-in on an Android 15 emulator, opened the reader in airplane mode before sign-in, and reopened an assigned passage offline after sign-in. Its package contains all 604 pages and word maps and declares no camera permission.

| Acceptance check | Evidence |
|---|---|
| Clean checkout and demo data | Native iOS builds exercised the seeded family and staff sign-in journeys. The bundled native reader can be opened directly on the invitation screen without contacting the account service. The Mac teacher workspace and Android family workspace were also exercised. |
| Each account reaches its own home | All ten seeded accounts authenticated. Role tests checked which pupils each account could see. The Android test opened six family accounts on a clean installation. |
| Teacher calls a pupil | Three independent Chrome profiles entered the invited OVH website and used Call student, Answer and Listen in. RTP counters showed actual delivery of the teacher’s video and voice, the pupil’s voice, and both voices plus video to the silent parent. The test used synthetic camera and microphone devices. |
| Live marking and recovery | A teacher marked word 1:1:2 in the hosted app. The pupil’s corresponding on-screen word gained a red outline and the saved record included its word ID and mistake type. A local native measurement captured a red-box frame in under one second. A separate reconnect test verified the stored mark. |
| End the lesson | SQL tests exercised transactional finish, next tasks, attendance, marks, draft creation, repeat submission of the same finish request and rejection of unauthorised changes. The hosted test also verified the session ended. |
| Register and parent update | A teacher can correct a register entry and retain the edit history. Parents can read a sent update and its simple version. Urdu and Arabic preferences are saved. Unreviewed template text has an English fallback and requires review before release. |
| Different pupils receive different practice | Seeded Ahmed has repeated word-level mistakes. Maryam has a separate hifz history. The practice and needs-help views derive their results from the pupil’s own marks and assignments. |
| Printed Quran and English | All 604 pages were compared with the source artwork. Target tests covered all 77,432 word centres, including Al-Fatiha and Juz 30. All 6,236 English verse translations are bundled. The reader explicitly shows when an English word gloss is unavailable. |
| In-person lesson | The native in-person flow uses the same word marking, grading and attendance features, with no media connection. |
| Hifz | A teacher can hide and reveal the printed text, grade the memorisation and revision parts heard, and set the next ranges. Simulator recordings verified Maryam’s hidden and revealed views. |
| Brief and disclosures | The project includes its one-page brief, product requirements, source attribution and dependency disclosures. |

The onboarding regression used new fictional users. It checked guardian consent, one-use invitation and device-code handling, a pupil’s first sign-in, transfer to an independent teacher, continued access to the same mark and lesson, and removal of the former teacher’s access.

The hosted gate passed 25 checks at the origin and another 25 through Cloudflare. They exercised anonymous, invited, expired and tampered sessions, direct API and private file access, and WebSocket upgrades. The public demo uses separate credentials from the local resettable seed.

## Before a pupil pilot

Have a qualified Quran reader check the edition and printed-word alignment. Obtain permission from a word-gloss publisher before adding English word meanings. Ask fluent Urdu and Arabic readers to review the parent templates. Have the madrasa verify its teaching staff, and agree qualification and safeguarding criteria before admitting independent teachers outside the invited demo.

Rehearse with an adult teacher and guardian on physical phones and a laptop, using actual microphones, camera, loudspeakers and the venue Wi-Fi. The browser and simulator checks used fictional accounts and synthetic media. Restricted-network connectivity, customer billing, store distribution and Windows operation have not been certified.

## Implemented contract changes

| Area | Change |
|---|---|
| Identity and pupil ownership | A stable pupil ID is independent of teacher and login. Guardians, assignments and one-use invitations support first registration, device login, transfers, withdrawal and later re-enrolment. Private invitation and reading-clock tables support these flows. |
| Teaching and attendance | Sessions persist the current page, hidden-text state, join time and attendance. One open lesson per teacher, pupil and mode supports resume. Row-linked marks retain the original word ID. An append-only attendance-edit history records corrections. |
| Lesson completion | The authenticated end-session endpoint forwards the caller to an idempotent database transaction that grades work, assigns the next tasks, saves notes and prepares a draft. Language is selected from the guardian’s preference. Sending a draft requires teacher approval. |
| Live controls | Lesson broadcast channels are private. The currently assigned teacher can publish changes. The pupil’s answer records attendance. The parent only subscribes. The call server explicitly creates rooms and a durable close operation terminates media after completion or withdrawal. |
| Reader | The approved King Fahd Complex printed-page edition and word-position index provide the stable word addresses. The licensed English translation is verse-level. The reader distinguishes unavailable glosses from available translations. |
| Deployment | Teacher and Family share a Flutter codebase with separate entry points. Native and web invited clients use the same OVH Supabase and LiveKit services. The browser gate and native invitation protect the HTTP and WebSocket routes. |

The [data contract](04-data-model.md), [service and event contract](05-architecture.md) and [numbered migrations](../supabase/migrations/) give the concrete fields, functions and permissions.

## Hosted acceptance after the room-management update

The Apple Silicon Mac release launched from its installed app bundle. A macOS UI test entered the invitation, signed in to OVH and displayed Amina’s three pupils. An authenticated native Realtime connection received the server’s replication acknowledgement. A normal Android 15 installation passed invitation and pupil sign-in and showed Ahmed’s task. The updated guardian screen on Android and web displayed the stop warning; cancelling kept the assignment intact. A separate local integration account completed actual withdrawal during a lesson and later re-enrolled with its record intact.

Three browser roles completed a call on the public Cloudflare route. Each remote participant received media packets from its authorised sources. The parent had no local tracks. A separate public run measured 91 milliseconds between the teacher’s end request and the pupil receiving LiveKit’s room-deleted event. The previous ticket could no longer enter the room, and the former session could not issue a fresh ticket. The hosted closure worker reported healthy and its queue drained.

The final four native rehearsals rendered a new mark after 68, 47, 39 and 142 milliseconds. The last run verified recovery after a missed incoming event, restored video, word mark and range after re-entry, and a normal lesson-ended screen when the server closed the room. The [52-second recording](../outputs/Madrasa-simulator-demo.mp4) contains synthetic video and no audio. The browser RTP checks supply the separate audio evidence.

The final Android APK opened the first page and the word at 1:1:1 from a fresh installation in airplane mode. After networking returned, the first invitation attempt showed the retry message. A second entry in the same running app succeeded, and the pupil’s task loaded. The test could not distinguish a transient network delay from an input-entry issue. The final iOS Simulator app launched to the invitation and offline-reader controls, and the ad-hoc signed Mac release passed strict bundle verification and launched.

## Hosted backend acceptance · 28 November 2026

The invited OVH demo runs database migrations 0015 and 0016 and the matching child-login function. A clean, isolated Supabase installation applied migrations 0001–0016 and the fictional seed. The access, foundation, media-closure, device-code and profile SQL checks passed. Onboarding exercised guardian consent, a one-use pupil sign-in, transfer, withdrawal and re-enrolment. A separate two-transaction test checked simultaneous lesson creation and assignment closure.

Three consecutive runs of `scripts/test_hosted_lesson.cjs` passed on the public hostname using separate teacher, pupil and parent browser sessions. Each run used its own fictional accounts and removed them after verification.

| Stage | Observed result |
|---|---|
| Sign-in | A guardian created a device code. It opened the correct pupil account once and refused a second use. |
| Shared Quran | Both family roles received the teacher's word mark on a private channel. The pupil could recover the stored mark after reconnecting. |
| Call permissions | The teacher sent camera and microphone tracks, the pupil sent audio, and the parent listened silently. Each browser received media packets from its expected sources. |
| Wrap-up | Ending the lesson disconnected all three roles, marked the pupil present, and created a draft. The parent could read the update after the teacher approved it. |

Daily database and configuration snapshots are scheduled on the origin with seven-day retention. Recovery from both the pre-upgrade and post-upgrade snapshots was tested in network-isolated containers. Each restore included the role definitions, both databases, pupil relationships, marks and access policies. Copies of the verified snapshots were also saved privately on the operator's Mac. Automatic off-host replication, production load capacity and failover remain unverified.
