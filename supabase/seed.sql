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
-- Ahmed reads At-Tariq (86, page 591); Maryam recites Al-Balad (90, page 594).
-- Lessons start at realistic evening times on the day they fall.
with lessons(n, pupil, days_ago, at_time, mode, track, start_word, end_word, page) as (values
  (401, 201, 20, time '17:30', 'online',    'reading', '86:1:1', '86:17:4', 591),
  (402, 201, 14, time '17:30', 'in_person', 'reading', '86:1:1', '86:17:4', 591),
  (403, 201,  8, time '18:00', 'online',    'reading', '86:1:1', '86:17:4', 591),
  (404, 201,  2, time '17:30', 'in_person', 'reading', '86:1:1', '86:17:4', 591),
  (405, 202, 19, time '18:30', 'in_person', 'hifz', '90:1:1', '90:10:2', 594),
  (406, 202, 13, time '18:30', 'online',    'hifz', '90:1:1', '90:10:2', 594),
  (407, 202,  7, time '19:00', 'in_person', 'hifz', '90:1:1', '90:10:2', 594),
  (408, 202,  1, time '18:30', 'online',    'hifz', '90:1:1', '90:10:2', 594)
), scheduled as (
  select lessons.*, (current_date - days_ago + at_time)::timestamptz as lesson_start from lessons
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
-- completed records, not scheduled or ringing calls. Times trail now() so they
-- are never in the future, and are clamped to stay on today's date.
insert into public.sessions
  (id, student_id, teacher_id, org_id, mode, track, started_at, joined_at, ended_at, attendance)
values
  (pg_temp.demo_id(409), pg_temp.demo_id(201), pg_temp.demo_id(102), pg_temp.demo_id(1),
   'online', 'reading', greatest(current_date::timestamptz, now() - interval '95 minutes'),
   greatest(current_date::timestamptz, now() - interval '95 minutes') + interval '8 minutes',
   greatest(current_date::timestamptz, now() - interval '95 minutes') + interval '22 minutes', 'late'),
  (pg_temp.demo_id(410), pg_temp.demo_id(202), pg_temp.demo_id(102), pg_temp.demo_id(1),
   'online', 'hifz', greatest(current_date::timestamptz, now() - interval '60 minutes'), null,
   greatest(current_date::timestamptz, now() - interval '60 minutes') + interval '15 minutes', 'absent');

with mistakes(n, lesson, word_id, kind) as (values
  (501, 401, '86:4:6',  'tajweed'),       (502, 401, '86:1:2',  'pronunciation'),
  (503, 402, '86:4:6',  'tajweed'),       (504, 402, '86:3:2',  'tajweed'),
  (505, 403, '86:4:6',  'tajweed'),       (506, 403, '86:9:3',  'stop'),
  (507, 404, '86:11:2', 'tajweed'),       (508, 404, '86:15:3', 'tajweed'),
  (509, 405, '90:1:1',  'forgot'),        (510, 405, '90:1:2',  'forgot'),
  (511, 406, '90:2:1',  'forgot'),        (512, 406, '90:2:2',  'pronunciation'),
  (513, 407, '90:3:1',  'forgot'),        (514, 407, '90:3:2',  'forgot'),
  (515, 408, '90:4:1',  'forgot'),        (516, 408, '90:4:2',  'wrong_word')
)
insert into public.marks (id, student_id, session_id, word_id, type, created_by, created_at)
select pg_temp.demo_id(m.n), s.student_id, s.id, m.word_id, m.kind,
       s.teacher_id, s.started_at + interval '5 minutes'
from mistakes m join public.sessions s on s.id = pg_temp.demo_id(m.lesson);

insert into public.tasks
  (id, student_id, kind, from_word, to_word, due_date, status, set_by, set_in_session)
values
  (pg_temp.demo_id(601), pg_temp.demo_id(201), 'reading', '86:1:1', '86:17:4',
   current_date, 'set', pg_temp.demo_id(102), pg_temp.demo_id(404)),
  (pg_temp.demo_id(602), pg_temp.demo_id(202), 'sabak', '90:11:1', '90:18:3',
   current_date, 'set', pg_temp.demo_id(102), pg_temp.demo_id(408)),
  (pg_temp.demo_id(603), pg_temp.demo_id(203), 'reading', '87:1:1', '87:19:3',
   current_date, 'set', pg_temp.demo_id(102), null),
  (pg_temp.demo_id(604), pg_temp.demo_id(202), 'sabqi', '89:1:1', '89:14:3',
   current_date, 'set', pg_temp.demo_id(102), pg_temp.demo_id(408)),
  (pg_temp.demo_id(605), pg_temp.demo_id(202), 'manzil', '91:1:1', '91:15:3',
   current_date, 'set', pg_temp.demo_id(102), pg_temp.demo_id(408));

insert into public.notes (id, student_id, author_id, kind, body, created_at)
values (pg_temp.demo_id(801), pg_temp.demo_id(201), pg_temp.demo_id(102), 'strength',
        'Ahmed read At-Tariq with a steady, confident pace today. Please keep practising the word we marked in the fourth verse.',
        (current_date - 2 + time '17:50')::timestamptz);

-- The appointment is already due (a quarter of an hour ago, never before midnight) so
-- the next online call links to it (migration 0017 links only when scheduled_at <= now()).
-- It does not create a session or ring a pupil.
insert into public.scheduled_lessons (id, student_id, teacher_id, org_id, scheduled_at)
values (pg_temp.demo_id(901), pg_temp.demo_id(201), pg_temp.demo_id(102),
        pg_temp.demo_id(1), greatest(current_date::timestamptz, now() - interval '15 minutes'));

-- English is the checked fallback. Parent-language preferences are recorded by
-- the insert trigger; these drafts still require a teacher's approval.
insert into public.parent_messages
  (id, student_id, session_id, language, body, body_simple, status, approved_by, sent_at)
values
  (pg_temp.demo_id(710), pg_temp.demo_id(201), pg_temp.demo_id(403), 'en',
   'Ahmed read At-Tariq well today. Please listen to him read it once a day, especially the fourth verse.',
   'Ahmed read well today. Please listen to him once a day.', 'draft', null, null),
  (pg_temp.demo_id(711), pg_temp.demo_id(202), pg_temp.demo_id(408), 'en',
   'Maryam is learning Al-Balad and remembered the opening verses nicely. Please ask her to recite them aloud before bed.',
   'Maryam did well with Al-Balad. Please ask her to recite it at bedtime.', 'draft', null, null),
  (pg_temp.demo_id(712), pg_temp.demo_id(201), pg_temp.demo_id(404), 'en',
   'Ahmed had a good lesson on At-Tariq and is reading more smoothly. Please keep up the daily reading.',
   'Ahmed read smoothly today. Please keep up the daily reading.', 'sent', pg_temp.demo_id(102),
   (current_date - 2 + time '18:10')::timestamptz);

-- BEGIN MARKETPLACE DEMO FIXTURES
-- This block also runs independently on a previously seeded local demo. Only
-- fill a missing profile or upgrade the unchanged historical school fixture.
do $$
declare
 school constant uuid:='00000000-0000-4000-8000-000000000001';
 individual constant uuid:='00000000-0000-4000-8000-000000000002';
 bilal constant uuid:='00000000-0000-4000-8000-000000000104';
 qualification constant text:='Individual Quran reading instruction and supervised tajweed practice (fictional demo qualification).';
begin
 if not exists(select from public.organisations where id=school and name='Al-Noor Madrasa' and kind='madrasa')
   or not exists(select from public.profiles p join auth.users u on p.id=u.id where p.id=bilal
     and p.org_id=individual and p.role='teacher' and u.email='bilal@madrasa.test') then
   raise exception 'Fictional demo accounts required';
 end if;
 insert into public.marketplace_listings(org_id,description,lesson_details,qualifications,video_url,rate_minor,currency,published)
 values(school,'Learn to read and memorise with a small team of Quran teachers. Each pupil has a named teacher and a weekly practice plan.',
   'Four 30-minute lessons each month. Reading and hifz places are available. The madrasa assigns a teacher.',
   'Our madrasa reviews its teaching team’s qualifications.','demo:revision',2500,'GBP',true)
 on conflict(org_id) do update set description=excluded.description,lesson_details=excluded.lesson_details,
   qualifications=excluded.qualifications,video_url=excluded.video_url
 where marketplace_listings.description='Quran reading and memorisation with individual lessons.'
   and marketplace_listings.rate_minor=2500 and marketplace_listings.currency='GBP'
   and marketplace_listings.published and marketplace_listings.lesson_details=''
   and marketplace_listings.qualifications='' and marketplace_listings.video_url is null;
 insert into public.marketplace_listings(org_id,description,lesson_details,qualifications,video_url,rate_minor,currency,published)
 values(individual,'Study one-to-one with Ustadh Bilal, working through short passages at your own pace.',
   'Four individual 25-minute reading lessons each month with Ustadh Bilal.',
   qualification,'demo:reading',3200,'GBP',true)
 on conflict do nothing;
 if found then
   perform public.set_individual_provider_approval(individual,bilal,qualification,true);
 end if;
end $$;
-- A second child lets the demo family request tuition while keeping Ahmed's class.
insert into public.students(id,full_name,track,picture)
values('00000000-0000-4000-8000-000000000205','Safa','reading','kite') on conflict(id) do nothing;
insert into public.guardians(student_id,parent_id,consent_at)
select s.id,p.id,now()
from public.students s join public.profiles p on p.id='00000000-0000-4000-8000-000000000108'
join auth.users u on u.id=p.id and u.email='ahmed.parent@madrasa.test'
where s.id='00000000-0000-4000-8000-000000000205' and s.full_name='Safa' and p.role='parent'
on conflict do nothing;
-- Seed stable programme IDs. Rehearsal refreshes preserve edits and retired offers.
insert into private.provider_programmes(id,org_id,title,lesson_details,rate_minor,currency,position,active)
values
 ('00000000-0000-4000-8000-000000000951','00000000-0000-4000-8000-000000000001','Reading foundations',
  'Four 25-minute individual reading lessons each month with an assigned teacher.',2400,'GBP',0,true),
 ('00000000-0000-4000-8000-000000000952','00000000-0000-4000-8000-000000000001','Hifz revision',
  'Eight 20-minute revision lessons each month. Bring a passage you have memorised.',4000,'GBP',1,true)
on conflict(id) do nothing;
-- This fictional review has the same attendance and guardian prerequisites as the review form.
insert into public.marketplace_reviews(org_id,student_id,parent_id,rating,body,created_at)
select '00000000-0000-4000-8000-000000000001',g.student_id,g.parent_id,5,
 'The teacher gives us one clear passage to practise after class. The weekly updates help me follow along.',
 now()-interval '1 day'
from public.guardians g join auth.users u on u.id=g.parent_id and u.email_confirmed_at is not null
where g.student_id='00000000-0000-4000-8000-000000000201'
 and g.parent_id='00000000-0000-4000-8000-000000000108' and u.email='ahmed.parent@madrasa.test' and g.consent_at is not null
 and exists(select from public.sessions s where s.org_id='00000000-0000-4000-8000-000000000001'
   and s.student_id=g.student_id and s.attendance in ('present','late') and s.ended_at is not null)
on conflict(org_id,student_id,parent_id) do nothing;
-- END MARKETPLACE DEMO FIXTURES

commit;
