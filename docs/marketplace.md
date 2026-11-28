# Marketplace and enrolment contract

## Who can browse

Signed-in parents and pupils can browse published provider profiles, watch teaching samples and read reviews, including during an active enrolment or pending departure. Parents can browse before creating their first pupil. The marketplace has no anonymous, teacher or admin browse access. Providers manage their own profile and requests through staff operations.

`browse_provider_profiles()` lists both madrasas and approved individual teachers. It returns provider identity, country, languages, tracks, description, lesson details, qualifications, monthly price, optional photo or logo URL, optional video and school programmes. Prices use integer minor units and an ISO currency code. Teaching samples use a direct HTTPS video or a bundled demo clip. The app does not take payments.

`provider_profile_reviews(p_org)` returns rating, body and creation time for a published profile. Parent and pupil IDs stay private. Opening a listing calls `record_provider_view(p_org)`. Each signed-in family account counts once per provider. Providers receive only their own aggregate view count.

## Publishing and programme prices

`my_provider_profile()` returns the current provider's editable profile, publication and verification status, and view count. A madrasa administrator manages its listing. An individual teacher manages their organisation-of-one listing. Madrasa teachers can manage family requests. Only administrators can edit their madrasa's listing.

`save_provider_profile_v2` saves description, base monthly price and currency, lesson details, qualifications, video, publication status, optional HTTPS image and programme list together. A school can have up to ten alternative programmes in addition to the main offer. Each has a stable UUID, title, details, monthly price and currency. Removing a programme retires that offer. Individual providers use their main offer. Earlier versions of the save operation leave the provider image and programmes intact.

An individual can prepare a draft while awaiting a qualification check. Trusted staff use service-role-only `set_individual_provider_approval` to approve the specific teacher and exact qualifications they reviewed. Changing those qualifications requires a new check before publishing. Revoking approval unpublishes the listing. The demo includes one fictional checked individual. Real provider verification still requires a designated operator and process.

## Asking to join

A parent selects a pupil they have consent for, or creates one through `create_family_pupil(name,track,consent)`. Browsing does not require selecting a pupil. Joining does. The pupil must have no open enrolment or active assignment.

- `request_marketplace_join(p_student,p_org)` requests the main offer.
- `request_marketplace_programme(p_student,p_org,p_programme)` requests a named school programme.
- Both operations store the price and currency at request time. A named programme also stores its title and ID. Later changes to prices or programme names cannot rewrite a family's original request. Older requests from before price snapshots may have no quoted price.
- Retrying the same pending request returns the original ID. A different offer at the same provider cannot silently replace that request. Pupils cannot request a place.
- Parents use `my_marketplace_requests(p_student)` to see their own requests. Receiving staff use `marketplace_requests_for_org()` and accept or decline through `review_marketplace_request(p_request,p_teacher,p_accept)`. Acceptance rechecks the listing, consent, chosen teacher and pupil availability. The approved individual teaches their own accepted pupils. A school assigns a teacher from its organisation.
- Acceptance opens one enrolment for the existing pupil and cancels competing pending requests. Pupil history remains attached to the same pupil ID.

The old name-only join path is closed. Older school-only browse callers keep their response shape. Calls through those compatibility endpoints still require a family role.

## Leaving and retaining history

`request_enrolment_leave(p_student)` records the guardian's request. `stop_student_lessons(p_student)` immediately stops active lessons and teaching assignments while keeping the pupil's history accessible to the family. A safety stop keeps the enrolment open until departure is confirmed. Families can browse throughout this process. Joining another provider becomes available after confirmed departure.

The responsible teacher uses `pending_enrolment_leaves()` and `confirm_enrolment_leave(p_enrolment)`. After a safety stop the queue exposes only the pending enrolment ID and request time. Support can use service-role-only `support_confirm_enrolment_leave(p_enrolment)` when needed. Confirmation closes remaining lessons and assignments and records who closed the enrolment. Transfers and invitations also respect the open enrolment.

## Writing a review

A consenting guardian with a confirmed email can create or update a review through `write_marketplace_review(p_student,p_org,p_rating,p_body)` after that pupil attended an ended lesson with the provider and was marked present or late. Each guardian can leave one review per pupil and provider. This verifies recorded attendance. It does not moderate the review text.

## Local showcase

The demo includes Al-Noor Madrasa with two named programmes and a fictional guardian review, and Ustadh Bilal with a checked individual profile. Ahmed's parent can browse for the whole family and use Safa, his unenrolled sibling, for the request walkthrough. Ahmed stays enrolled for the separate call demonstration.

After applying the local migrations, run `scripts/seed_marketplace_demo.sh` to add these fixtures to a running seeded local demo. It preserves provider edits, reviews, lesson history and existing requests. A clean database reset loads them with the normal seed.

## Showcase data, ratings and live refresh

`scripts/seed_marketplace_showcase.sh` adds four more fictional providers (Dar Al-Huda Institute, Bayt Al-Quran Academy, Ustadha Khadija, Ustadh Hamza), three more programmes and 27 fictional reviews from eight fictional families to a running local demo. It is separate from the normal seed, so a clean reset and the SQL tests still see two providers. It can be run again safely. These reviews are inserted directly and do not come from recorded attendance, so do not describe them as verified.

The family directory shows each provider's average rating and review count, read with one `provider_profile_reviews` call per provider. Families can filter by provider kind and track and sort by rating, review count, price or name. A profile shows the average, a bar for each rating and the reviews as cards. Reviews carry no name.

The directory, an open profile and a family's request status refresh themselves every few seconds through the existing calls, with no new backend contract. The staff request queue already refreshed every ten seconds. A small Live badge pulses each time fresh data arrives.
