# Seed notes (fictional demo data)

Source: `supabase/seed.sql`. All word IDs were checked against `app/assets/quran/pages/N.json`. Dates are relative to the reset day.

| Pupil | Task | Range | Page(s) |
|---|---|---|---|
| Ahmed (201) | reading (601) | `86:1:1` to `86:17:4` (At-Tariq) | 591 |
| Maryam (202) | sabak (602) | `90:11:1` to `90:18:3` (Al-Balad) | 594 |
| Maryam | sabqi (604) | `89:1:1` to `89:14:3` (Al-Fajr) | 593 |
| Maryam | manzil (605) | `91:1:1` to `91:15:3` (Ash-Shams) | 595 |
| Zayd (203) | reading (603) | `87:1:1` to `87:19:3` (Al-A'la) | 591 and 592 |

Lessons: Ahmed 401 to 404 span `86:1:1` to `86:17:4`, page 591. Maryam 405 to 408 span `90:1:1` to `90:10:2`, page 594.

## Marks

| Pupil | Repeated word (3 lessons) | Other marks |
|---|---|---|
| Ahmed | `86:4:6` (tajweed, lessons 401, 402, 403) | `86:1:2` pronunciation, `86:3:2` tajweed, `86:9:3` stop, `86:11:2` tajweed, `86:15:3` tajweed |
| Maryam | none; mostly `forgot` | `90:1:1`, `90:1:2`, `90:2:1`, `90:3:1`, `90:3:2`, `90:4:1` forgot; `90:2:2` pronunciation; `90:4:2` wrong_word |

## Times (database session timezone)

- Past lessons: Ahmed 17:30 (401, 402, 404) and 18:00 (403). Maryam 18:30 (405, 406, 408) and 19:00 (407).
- Today: Ahmed late entry 409 starts 95 minutes ago (joined 8 minutes later). Maryam absent entry 410 starts 60 minutes ago. Both are clamped to today's date.
- Appointment 901 (Ahmed): 15 minutes ago, clamped to midnight. It cannot be a future time: migration 0017 links only appointments with `scheduled_at <= now()`, and `seed_review.sql` relies on that.
- Note 801: 2 days ago 17:50. Sent update 712: 2 days ago 18:10.

## Other places that hard-code the old seed values (not edited)

Seed-dependent, update next:
- `app/integration_test/lesson_demo_test.dart` (`1:4:2`, `1:1:1`/`1:7:3`, `112:1:1`/`112:4:5`, `113:1:1`)
- `app/integration_test/lesson_demo/teacher_workspace_call.cjs` (`1:4:2`)
- `app/integration_test/teacher_workspace_test.dart` (`1:1:1`)
- `scripts/test_onboarding.py`, `scripts/test_hosted_lesson.cjs` (check for old IDs or text)
- `docs/verification.md`, `docs/03-features.md`, `docs/08-build-plan.md` (prose mentions of Al-Fatihah or the old IDs)

Probably self-contained unit fixtures (check, usually no change): `app/test/auth/student_study_test.dart`, `app/test/models/row_decoding_test.dart`, `app/test/quran/reader_test.dart`, `app/test/profile/student_progress_test.dart`, `app/test/parent/family_updates_test.dart`, `app/test/lesson/wrap_up_test.dart`, `app/test/lesson/lesson_local_test.dart`, `app/test/lesson/lesson_channel_test.dart`.

`app/test/profile/b3_contract.sql` still inserts its own temporary session on `1:1:1`; that is test-owned data and is unchanged.
