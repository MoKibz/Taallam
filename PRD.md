# Madrasa Platform — product requirements

28 November 2026 · Product requirements and proposed pilot pricing. The [verification report](docs/verification.md) records what the demo delivers.

## Purpose

Help a teacher pick up exactly where a pupil left off, whether the last lesson happened at the mosque or on a call. A pupil should know what to practise today. A parent should understand how the lesson went and what to do at home.

## Two apps, one learning record

| Experience | First screen | Main actions |
|---|---|---|
| Teacher & Madrasa, initially on Mac | My pupils, with the next task and a reason beside anyone needing help | Call, start an in-person lesson, teach, correct the register, review updates |
| Family, on iPhone and Android, student view | Today’s task and practice | Answer the teacher, follow the page, see corrections, log reading |
| Same Family app, parent view | My children, current lesson and latest approved update | Accept an invitation, open the child’s sign-in code, listen silently, review attendance and progress |
| Organiser view in the Mac app | Teachers, pupils, assignments and invitations | Add staff, manage assignments and review lesson records |

Build both apps in one Flutter project on the Mac. Share the Quran reader, learning records and accessibility work. Each app opens directly into its own experience. A child using a shared phone needs the parent to unlock the parent view. The parent can manage more than one child.

## From joining to the next lesson

1. A madrasa adds its staff and invites a pupil through the parent. An independent teacher can teach a family that has directly accepted them. Families can request to join a participating madrasa. A guardian must consent before assignment.
2. The teacher opens a pupil and sees their current range and recent difficulties. Call starts an online lesson. Start in person opens the same teaching tools without turning on a camera or microphone.
3. During a call the pupil hears and sees the teacher. The pupil uses audio only. A parent can join and leave silently, and the teacher sees when a parent is listening. The service enforces these roles. Screen sharing and private teacher–child chat are excluded.
4. The teacher turns the page, selects a start and end word, then taps a mistaken word, chooses the mistake type and can add a note. A rounded red outline appears around the same word on the child’s device. The teacher can undo it. Page, range, hidden text and saved marks recover after a connection drops.
5. The teacher grades the task, sets the next range and ends the lesson. Attendance, range, marks and notes go into the pupil’s record. Finishing twice after a connection problem must produce one result. The teacher can correct attendance, with a history of who changed what and when.
6. The app drafts a short parent update from those facts. The teacher can edit, see the simple-reading version and approve it. Only then does it appear in the parent’s app. Provide English, Urdu and Arabic templates. Urdu and Arabic need a fluent speaker to check before release. Show the teacher when English is used as a fallback.
7. The pupil practises repeated mistakes, words from the latest lesson and their open task. The teacher sees who needs help and why under the rules in the feature spec. Reading and hifz share the same record. Hifz supports new memorisation, recent revision and older revision, with separate grades and a teacher control to hide the pupil’s text. A change of teacher preserves the history and ends the former teacher’s access when their assignment ends.

## What a verified bilingual Quran means

- Use licensed source files for the Madani printed-page layout, its fonts, word-by-word English meanings and a named English verse translation. Record the edition, source, permission to distribute and file checksum. Compare the rendered pages with the source edition, and have a qualified reader check sample pages before calling them verified.
- Preserve every Arabic character and mark supplied by the edition. Tapping an Arabic word opens its supplied English meaning. Turning on English shows the translation beneath the corresponding verse. Tapping that verse translation can highlight its Arabic verse. English and Arabic express ideas in different word orders, so the product promises word meanings and verse alignment, not a literal English equivalent for every Arabic character.
- Teacher annotations sit over the page and follow an exact word across screen sizes. The teacher can mark a word on the Mac while a child sees the correct outline on a narrow phone. Translation, larger text and annotations must leave the underlying source intact.
- The product target is the full Quran available for offline reading after the licensed content is installed. The first device demonstration covers Al-Fatiha and all of Juz 30. Before offering the full edition, check all expected pages and word references for coverage, font loading, meaning and translation links. Identify any unavailable content explicitly. Live calls and shared marking require a connection.

## Release and verification

- Build the foundation first, including role access, fictional accounts, student-owned records and the shared reader interface. Continue through the reader, calls, pupil records/register and parent experience as separately owned agent assignments. The lead owns shared decisions, reviews each change and tests the joined-up product. Finish hifz, accessibility, the hackathon brief and the backup demo recording.
- Use the existing OVH setup as the proposed home for a separately managed Madrasa service. The proposed address is madrasa.synthetiq.uk. Before deciding where to carry live calls, test a teacher on Wi-Fi and a pupil on mobile data. A dedicated calling service is an option if the existing server cannot reliably carry the call.
- Accept the demo after three consecutive end-to-end runs with fictional accounts. Verify a mark reaches the second device in under a second and survives reconnect. Verify student audio only, silent parent access, consent, and that unapproved messages stay private. Demonstrate a register correction, different practice for Ahmed and Maryam, Ahmed’s repeated-word reason, an in-person lesson and Maryam grading a sabak with text hidden on her device. Run from a clean checkout with seed data, review small-screen and right-to-left layouts, and record which real devices passed.
- Recording remains a later feature. Any future recording expires 48 hours after the lesson. Keep payment collection, public listings for independent teachers and AI features outside this release. Disclose libraries and content sources as they are added.

## Product choices for the owner

Default to tap-for-meaning plus an optional verse translation. An optional study view could put English under every Arabic word if families prefer to study that way. The default preserves the printed page during lessons.

Default to the Mac for the first teacher release. A teacher iPad edition is a possible next target for marking beside a pupil at the mosque. The Family app serves both parent and child from the first release.

The phrase “manage the currency” needs clarification. Curriculum and pupil management are part of the teacher experience. Fees, balances, and payments would require a separate decision about the job the madrasa needs to do.

## Commercial model for the pilot

A family may bring its existing pupil profile directly to a qualified independent Quran teacher, including when moving from a madrasa. The parent approves the new teaching relationship. The incoming teacher sees the pupil’s existing record, and a teacher whose assignment has ended loses access. Qualifications and safeguarding checks need an agreed reviewer and criteria before independent teachers are publicly listed. Direct invitations remain the initial route.

One seat covers one active pupil with the provider. A parent listening, independent practice, and an in-person lesson use no extra seats or call allowance. Within one madrasa a pupil counts once across its teachers. Leaving releases the provider’s seat and preserves the family’s record.

| Proposed UK plan | Monthly price to test | Active pupils | Live classes per pupil each month |
|---|---:|---:|---|
| Free Individual | £0 | 5 | 3 of up to 30 minutes |
| Individual | £15 | 10 | 3 of up to 35 minutes |
| Madrasa / Enterprise | £49 | 30 | 3 of up to 35 minutes |

These allowances replace the earlier pooled-hour pricing proposal for commercial planning. The free tier supports 5–7.5 teaching hours at 20–30 minutes per class. The Individual maximum is 17.5 hours, and the Madrasa maximum is 52.5. Show remaining classes for each pupil. A reconnect during one lesson counts as the same class. Keep independent study and access to the learning record available after the monthly allowance is used.

Pilot cost illustration for £15 web subscriptions: assume one fully used free account for each fully used paid account, two participants, 0.5 GB delivered per teaching hour and a planning conversion of £0.80/US dollar. Allocate £9.01/month for a separate server and £40/month for managed calling. Across the platform, calling includes 150,000 participant-minutes and 250 GB, then £0.0004/minute and £0.096/GB at the assumed conversion. Allow about £0.53 per subscription for a standard UK card and subscription billing. With 10 paying teachers, about £9.57 remains per subscription. With 25, about £12.27 remains. These are before VAT adjustments, support, qualification checks and other business expenses. Measure actual traffic and free-to-paid uptake before promising permanent prices.

An alternative for regular weekly teaching is eight classes of up to 35 minutes per paid pupil each month. With 25 paying accounts and the same free allowance, this leaves about £10.67 per subscription under the same assumptions, including time and traffic overages. Test both offers with teachers.

[OVH UK VPS](https://www.ovhcloud.com/en-gb/vps/) · [LiveKit](https://livekit.com/pricing) · [Stripe UK](https://stripe.com/gb/pricing) · [Stripe Billing](https://stripe.com/gb/billing/pricing)
