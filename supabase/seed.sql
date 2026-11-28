-- Fictional accounts for a resettable local demo. Numbers remain stable across resets.
begin;

create function pg_temp.demo_id(n integer) returns uuid
language sql immutable strict as $$
  select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid
$$;

insert into public.organisations
  (id, name, kind, country, languages, tracks, plan, minutes_per_month, seats)
values
  (pg_temp.demo_id(1), 'Al-Noor Madrasa', 'madrasa', 'GB',
   array['en','ur','ar'], array['reading','hifz'], 'free', 180, 5),
  (pg_temp.demo_id(2), 'Ustadh Bilal', 'individual', 'GB',
   array['en'], array['reading'], 'free', 180, 5);

create temporary table demo_accounts (
  n integer primary key, login text, full_name text, role text, language text, org integer
) on commit drop;

insert into demo_accounts values
  (101, 'admin',        'Safiya Noor',   'admin',   'en', 1),
  (102, 'amina',        'Ustadha Amina', 'teacher', 'en', 1),
  (103, 'yusuf',        'Ustadh Yusuf',  'teacher', 'en', 1),
  (104, 'bilal',        'Ustadh Bilal',  'teacher', 'en', 2),
  (105, 'ahmed',        'Ahmed',         'student', 'en', null),
  (106, 'maryam',       'Maryam',        'student', 'en', null),
  (107, 'zayd',         'Zayd',          'student', 'en', null),
  (108, 'ahmed.parent', 'Samira Noor',   'parent',  'ur', null),
  (109, 'maryam.parent','Hana Mir',      'parent',  'ar', null),
  (110, 'zayd.parent',  'Idris Ray',     'parent',  'en', null);

insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  confirmation_token, recovery_token, email_change_token_new, email_change,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select '00000000-0000-0000-0000-000000000000', pg_temp.demo_id(n),
       'authenticated', 'authenticated', login || '@madrasa.test',
       extensions.crypt('Madrasa-Demo-2026!', extensions.gen_salt('bf')),
       now(), '', '', '', '',
       '{"provider":"email","providers":["email"]}'::jsonb,
       jsonb_build_object('full_name', full_name), now(), now()
from demo_accounts;

insert into auth.identities
  (id, provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select pg_temp.demo_id(n), pg_temp.demo_id(n)::text, pg_temp.demo_id(n),
       jsonb_build_object('sub', pg_temp.demo_id(n), 'email', login || '@madrasa.test',
                          'email_verified', true, 'phone_verified', false),
       'email', null, now(), now()
from demo_accounts;

insert into public.profiles (id, full_name, role, language, org_id)
select pg_temp.demo_id(n), full_name, role, language, pg_temp.demo_id(org)
from demo_accounts;

insert into public.students (id, profile_id, full_name, track, mushaf_layout, picture, home_org_id)
values
  (pg_temp.demo_id(201), pg_temp.demo_id(105), 'Ahmed', 'reading', 'madani15', 'car', pg_temp.demo_id(1)),
  (pg_temp.demo_id(202), pg_temp.demo_id(106), 'Maryam', 'hifz',   'madani15', 'kite', pg_temp.demo_id(1)),
  (pg_temp.demo_id(203), pg_temp.demo_id(107), 'Zayd', 'reading',  'madani15', 'rocket', pg_temp.demo_id(1));

-- A pending family invitation has no guardian consent or assignment yet.
-- The test-only code is intentionally fictional; only its digest is stored.
insert into public.students (id, full_name, track, home_org_id)
values (pg_temp.demo_id(204), 'Aaliyah', 'reading', pg_temp.demo_id(1));
insert into private.invites (digest, kind, student_id, teacher_id, org_id, recipient, expires_at)
values (encode(extensions.digest('fictional-family-invite', 'sha256'), 'hex'), 'family',
        pg_temp.demo_id(204), pg_temp.demo_id(102), pg_temp.demo_id(1),
        'aaliyah.parent@madrasa.test', now() + interval '7 days');

insert into public.guardians (student_id, parent_id, consent_at)
select pg_temp.demo_id(201 + n), pg_temp.demo_id(108 + n), now() - interval '29 days'
from generate_series(0, 2) n;

insert into public.assignments (id, student_id, teacher_id, org_id, started_at)
select pg_temp.demo_id(301 + n), pg_temp.demo_id(201 + n), pg_temp.demo_id(102),
       pg_temp.demo_id(1), now() - interval '28 days'
from generate_series(0, 2) n;

-- Seed dates move with reset day so the 30-day pattern window remains demonstrable.
with lessons(n, pupil, days_ago, mode, track, start_word, end_word, page) as (values
  (401, 201, 20, 'online',    'reading', '1:1:1', '1:7:3', 1),
  (402, 201, 14, 'in_person', 'reading', '1:1:1', '1:7:3', 1),
  (403, 201,  8, 'online',    'reading', '1:1:1', '1:7:3', 1),
  (404, 201,  2, 'in_person', 'reading', '1:1:1', '1:7:3', 1),
  (405, 202, 19, 'in_person', 'hifz', '112:1:1', '112:4:5', 604),
  (406, 202, 13, 'online',    'hifz', '112:1:1', '112:4:5', 604),
  (407, 202,  7, 'in_person', 'hifz', '112:1:1', '112:4:5', 604),
  (408, 202,  1, 'online',    'hifz', '112:1:1', '112:4:5', 604)
), scheduled as (
  select lessons.*, now() - days_ago * interval '1 day' as lesson_start from lessons
)
insert into public.sessions
  (id, student_id, teacher_id, org_id, mode, track, started_at, joined_at, ended_at,
   from_word, to_word, current_page, text_hidden, attendance)
select pg_temp.demo_id(n), pg_temp.demo_id(pupil), pg_temp.demo_id(102), pg_temp.demo_id(1),
       mode, track, lesson_start,
       case when mode = 'online' then lesson_start + interval '5 seconds' end,
       lesson_start + interval '15 minutes', start_word, end_word, page, false, 'present'
from scheduled;

-- Today's register includes a late arrival and a missed lesson. These are
-- completed records, not scheduled or ringing calls.
insert into public.sessions
  (id, student_id, teacher_id, org_id, mode, track, started_at, joined_at, ended_at, attendance)
values
  (pg_temp.demo_id(409), pg_temp.demo_id(201), pg_temp.demo_id(102), pg_temp.demo_id(1),
   'online', 'reading', now(), now(), now(), 'late'),
  (pg_temp.demo_id(410), pg_temp.demo_id(202), pg_temp.demo_id(102), pg_temp.demo_id(1),
   'online', 'hifz', now(), null, now(), 'absent');

with mistakes(n, lesson, word_id, kind) as (values
  (501, 401, '1:4:2',   'tajweed'),       (502, 401, '1:1:2',   'pronunciation'),
  (503, 402, '1:4:2',   'tajweed'),       (504, 402, '1:3:2',   'tajweed'),
  (505, 403, '1:4:2',   'tajweed'),       (506, 403, '1:5:2',   'stop'),
  (507, 404, '1:6:2',   'tajweed'),       (508, 404, '1:7:2',   'tajweed'),
  (509, 405, '112:1:1', 'forgot'),        (510, 405, '112:1:2', 'forgot'),
  (511, 406, '112:2:1', 'forgot'),        (512, 406, '112:2:2', 'pronunciation'),
  (513, 407, '112:3:1', 'forgot'),        (514, 407, '112:3:2', 'forgot'),
  (515, 408, '112:4:1', 'forgot'),        (516, 408, '112:4:2', 'wrong_word')
)
insert into public.marks (id, student_id, session_id, word_id, type, created_by, created_at)
select pg_temp.demo_id(m.n), s.student_id, s.id, m.word_id, m.kind,
       s.teacher_id, s.started_at + interval '5 minutes'
from mistakes m join public.sessions s on s.id = pg_temp.demo_id(m.lesson);

insert into public.tasks
  (id, student_id, kind, from_word, to_word, due_date, status, set_by, set_in_session)
values
  (pg_temp.demo_id(601), pg_temp.demo_id(201), 'reading', '1:1:1', '1:7:3',
   current_date, 'set', pg_temp.demo_id(102), pg_temp.demo_id(404)),
  (pg_temp.demo_id(602), pg_temp.demo_id(202), 'sabak', '113:1:1', '113:3:4',
   current_date, 'set', pg_temp.demo_id(102), pg_temp.demo_id(408)),
  (pg_temp.demo_id(603), pg_temp.demo_id(203), 'reading', '1:1:1', '1:3:2',
   current_date, 'set', pg_temp.demo_id(102), null),
  (pg_temp.demo_id(604), pg_temp.demo_id(202), 'sabqi', '112:1:1', '112:4:5',
   current_date, 'set', pg_temp.demo_id(102), pg_temp.demo_id(408)),
  (pg_temp.demo_id(605), pg_temp.demo_id(202), 'manzil', '1:1:1', '1:7:3',
   current_date, 'set', pg_temp.demo_id(102), pg_temp.demo_id(408));

insert into public.notes (id, student_id, author_id, kind, body, created_at)
values (pg_temp.demo_id(801), pg_temp.demo_id(201), pg_temp.demo_id(102), 'strength',
        'Ahmed read steadily. Continue practising the marked words.', now() - interval '2 days');

-- The appointment is due now and does not create a session or ring a pupil.
insert into public.scheduled_lessons (id, student_id, teacher_id, org_id, scheduled_at)
values (pg_temp.demo_id(901), pg_temp.demo_id(201), pg_temp.demo_id(102),
        pg_temp.demo_id(1), now());

-- English is the checked fallback. Parent-language preferences are recorded by
-- the insert trigger; these drafts still require a teacher's approval.
insert into public.parent_messages
  (id, student_id, session_id, language, body, body_simple, status, approved_by, sent_at)
values
  (pg_temp.demo_id(710), pg_temp.demo_id(201), pg_temp.demo_id(403), 'en',
   'Ahmed completed a reading lesson. Please practise the marked words.',
   'Ahmed read today. Please practise.', 'draft', null, null),
  (pg_temp.demo_id(711), pg_temp.demo_id(202), pg_temp.demo_id(408), 'en',
   'Maryam completed a hifz lesson. Please review the marked words.',
   'Maryam read today. Please review.', 'draft', null, null),
  (pg_temp.demo_id(712), pg_temp.demo_id(201), pg_temp.demo_id(404), 'en',
   'Ahmed completed a reading lesson. Please continue the reading task.',
   'Ahmed read today. Please practise.', 'sent', pg_temp.demo_id(102), now() - interval '2 days');

commit;
