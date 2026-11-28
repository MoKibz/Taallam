-- Marketplace showcase: extra fictional providers and reviews for a demo.
--
-- Everything here is made up. No provider, teacher, parent, child or review is real.
-- This file is NOT part of the normal seed, so a clean reset and the SQL tests still
-- see exactly the two providers they expect. Apply it on top of a seeded local demo
-- with scripts/seed_marketplace_showcase.sh. It can be run again safely: it never
-- overwrites a row that already exists.
--
-- The reviews are inserted directly. They do not come from recorded attendance the
-- way a review written in the app does, so do not present them as verified.
begin;

create function pg_temp.demo_id(n integer) returns uuid
language sql immutable strict as $$
  select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid
$$;

do $$
begin
  if not exists (select from public.organisations where id = pg_temp.demo_id(1) and name = 'Al-Noor Madrasa')
     or not exists (select from public.organisations where id = pg_temp.demo_id(2) and name = 'Ustadh Bilal') then
    raise exception 'Fictional demo accounts required: seed the local demo first';
  end if;
end $$;

-- ---------------------------------------------------------------- providers

insert into public.organisations
  (id, name, kind, country, languages, tracks, plan, minutes_per_month, seats)
values
  (pg_temp.demo_id(3), 'Dar Al-Huda Institute', 'madrasa', 'GB',
   array['en','ar'], array['reading','hifz'], 'free', 180, 5),
  (pg_temp.demo_id(4), 'Ustadha Khadija', 'individual', 'GB',
   array['en','ur'], array['hifz'], 'free', 180, 5),
  (pg_temp.demo_id(5), 'Bayt Al-Quran Academy', 'madrasa', 'GB',
   array['en','ur'], array['reading'], 'free', 180, 5),
  (pg_temp.demo_id(6), 'Ustadh Hamza', 'individual', 'GB',
   array['en','ar'], array['reading','hifz'], 'free', 180, 5)
on conflict (id) do nothing;

create temporary table showcase_accounts (
  n integer primary key, login text, full_name text, role text, language text, org integer
) on commit drop;

insert into showcase_accounts values
  (111, 'khadija',         'Ustadha Khadija', 'teacher', 'en', 4),
  (112, 'hamza',           'Ustadh Hamza',    'teacher', 'en', 6),
  (121, 'showcase.nadia',  'Nadia Karim',     'parent',  'en', null),
  (122, 'showcase.omar',   'Omar Siddiq',     'parent',  'en', null),
  (123, 'showcase.layla',  'Layla Haddad',    'parent',  'ar', null),
  (124, 'showcase.tariq',  'Tariq Aziz',      'parent',  'ur', null),
  (125, 'showcase.farah',  'Farah Malik',     'parent',  'en', null),
  (126, 'showcase.bilqis', 'Bilqis Rahman',   'parent',  'en', null),
  (127, 'showcase.imran',  'Imran Shah',      'parent',  'ur', null),
  (128, 'showcase.zainab', 'Zainab Qureshi',  'parent',  'en', null);

-- These accounts exist only so the rows below have an owner. They have no password
-- and cannot sign in.
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  confirmation_token, recovery_token, email_change_token_new, email_change,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select '00000000-0000-0000-0000-000000000000', pg_temp.demo_id(n),
       'authenticated', 'authenticated', login || '@madrasa.test', '', now(), '', '', '', '',
       '{"provider":"email","providers":["email"]}'::jsonb,
       jsonb_build_object('full_name', full_name), now(), now()
from showcase_accounts
on conflict (id) do nothing;

insert into public.profiles (id, full_name, role, language, org_id)
select pg_temp.demo_id(n), full_name, role, language, pg_temp.demo_id(org)
from showcase_accounts
on conflict (id) do nothing;

-- Richer wording for the two providers in the normal seed, only while they still
-- carry the seed wording. An edit made in the profile editor is left alone.
update public.marketplace_listings set
  description = 'A small madrasa where every pupil has one named teacher for reading and memorisation. Teachers mark the exact words a child finds hard, set one clear passage to practise, and send home a short update after each lesson.',
  lesson_details = 'Four 30-minute one-to-one lessons each month, online or at the madrasa. Reading and hifz places are available. The madrasa assigns the teacher.',
  qualifications = 'The madrasa checks each teacher’s ijazah and safeguarding training before they teach (fictional demo statement).'
where org_id = pg_temp.demo_id(1)
  and description = 'Learn to read and memorise with a small team of Quran teachers. Each pupil has a named teacher and a weekly practice plan.';

insert into public.marketplace_listings
  (org_id, description, lesson_details, qualifications, video_url, rate_minor, currency, published)
values
  (pg_temp.demo_id(3),
   'A teaching institute with separate reading and hifz classes for ages 6 to 16. Pupils keep the same teacher all year, and parents can listen in to any lesson.',
   'Four 30-minute one-to-one lessons each month. Lessons run after school on weekdays and on Saturday mornings.',
   'The institute reviews its teachers’ qualifications and safeguarding checks each year (fictional demo statement).',
   'demo:reading', 3000, 'GBP', true),
  (pg_temp.demo_id(4),
   'One-to-one hifz with Ustadha Khadija. Each lesson has new memorisation, recent revision and older revision, so nothing learned is left behind.',
   'Eight 20-minute hifz lessons each month, with a revision plan for the days between.',
   'Memorised the Quran and has taught hifz to children for nine years (fictional demo qualification).',
   'demo:revision', 3800, 'GBP', true),
  (pg_temp.demo_id(5),
   'A friendly start for young readers. Short lessons, patient teachers, and a simple practice task a child can do alone at home.',
   'Four 20-minute one-to-one reading lessons each month for beginners aged 5 to 10.',
   'The academy checks its teachers’ training and references before they join (fictional demo statement).',
   'demo:reading', 2200, 'GBP', true),
  (pg_temp.demo_id(6),
   'Reading and tajweed with Ustadh Hamza, for children and teenagers who can already read and want to read correctly and with confidence.',
   'Four 30-minute one-to-one lessons each month, with a recap of the words to go over after each one.',
   'Ijazah in Hafs recitation and six years teaching tajweed to teenagers (fictional demo qualification).',
   'demo:reading', 2800, 'GBP', true)
on conflict (org_id) do nothing;

select public.set_individual_provider_approval(pg_temp.demo_id(4), pg_temp.demo_id(111), l.qualifications, true)
from public.marketplace_listings l
where l.org_id = pg_temp.demo_id(4)
  and not exists (select from private.provider_approvals a where a.org_id = l.org_id);
select public.set_individual_provider_approval(pg_temp.demo_id(6), pg_temp.demo_id(112), l.qualifications, true)
from public.marketplace_listings l
where l.org_id = pg_temp.demo_id(6)
  and not exists (select from private.provider_approvals a where a.org_id = l.org_id);

insert into private.provider_programmes (id, org_id, title, lesson_details, rate_minor, currency, position, active)
values
  (pg_temp.demo_id(953), pg_temp.demo_id(3), 'Hifz foundations',
   'Eight 25-minute lessons each month for pupils starting to memorise, beginning with the short surahs.', 4500, 'GBP', 0, true),
  (pg_temp.demo_id(954), pg_temp.demo_id(3), 'Saturday reading',
   'Four 30-minute reading lessons each month, on Saturday mornings only.', 2600, 'GBP', 1, true),
  (pg_temp.demo_id(955), pg_temp.demo_id(5), 'First steps',
   'Eight 15-minute lessons each month for children learning the letters and joining them.', 3000, 'GBP', 0, true)
on conflict (id) do nothing;

-- ---------------------------------------------------------------- fictional families who left reviews

insert into public.students (id, full_name, track, picture)
values
  (pg_temp.demo_id(221), 'Yahya',   'reading', 'rocket'),
  (pg_temp.demo_id(222), 'Hafsa',   'hifz',    'kite'),
  (pg_temp.demo_id(223), 'Ibrahim', 'reading', 'boat'),
  (pg_temp.demo_id(224), 'Sumayya', 'hifz',    'ball'),
  (pg_temp.demo_id(225), 'Musa',    'reading', 'plane'),
  (pg_temp.demo_id(226), 'Asma',    'reading', 'bike'),
  (pg_temp.demo_id(227), 'Dawud',   'hifz',    'car'),
  (pg_temp.demo_id(228), 'Ruqayya', 'reading', 'kite')
on conflict (id) do nothing;

insert into public.guardians (student_id, parent_id, consent_at)
select pg_temp.demo_id(220 + n), pg_temp.demo_id(120 + n), now() - interval '120 days'
from generate_series(1, 8) n
on conflict do nothing;

create temporary table showcase_reviews (
  org integer, family integer, rating integer, days_ago integer, body text
) on commit drop;

insert into showcase_reviews values
  -- Al-Noor Madrasa
  (1, 1, 5,   3, 'My son used to guess at words he did not know. Now his teacher marks the exact word and he practises just that. His reading is noticeably steadier after two months.'),
  (1, 2, 5,   9, 'I listen in to the lesson while I cook. Hearing how patient the teacher is with my daughter is what made me trust this madrasa.'),
  (1, 3, 4,  16, 'Very good teaching and a clear update after every lesson. We would like one more evening slot, which is why it is four stars and not five.'),
  (1, 4, 5,  24, 'We changed teacher in September and the new teacher already knew which surahs needed revision. Nothing was lost.'),
  (1, 5, 5,  41, 'The short message after class tells me what to practise and for how long. I do not read Arabic well, so that helps a great deal.'),
  (1, 6, 4,  58, 'Good, kind teachers. The first week took a little setting up on our old tablet, but it has worked well since.'),
  -- Ustadh Bilal
  (2, 2, 5,   2, 'Ustadh Bilal is calm and never rushes. My daughter looks forward to the lesson now, which I did not expect.'),
  (2, 5, 5,  12, 'He picks a short passage and stays on it until it is right. My son’s tajweed mistakes have dropped a lot.'),
  (2, 7, 4,  27, 'Clear, structured lessons. Only one lesson a week was available when we joined.'),
  (2, 8, 5,  45, 'After each lesson I get two lines on how it went and what to go over. Simple and honest.'),
  -- Dar Al-Huda Institute
  (3, 1, 5,   5, 'The hifz class is well organised: new lines, recent revision, then older revision. My son knows what is expected every day.'),
  (3, 3, 5,  11, 'The teacher noticed my daughter kept slipping on the same word in three lessons and gave her a small exercise for it. That attention is rare.'),
  (3, 4, 4,  19, 'Strong teaching. Saturday mornings fill up fast, so ask early.'),
  (3, 6, 5,  33, 'We moved city and kept the same teacher online. His record came with him.'),
  (3, 8, 3,  52, 'The teaching is good, but our lesson time was changed twice in the first month. It has been steady since.'),
  -- Ustadha Khadija
  (4, 2, 5,   1, 'My daughter has memorised four new surahs this term and, more importantly, has not forgotten the old ones. The revision plan works.'),
  (4, 4, 5,   8, 'Ustadha Khadija is gentle but she does not let a mistake pass. Exactly what we wanted for hifz.'),
  (4, 7, 5,  21, 'Short lessons, often. That suits my son far better than one long lesson a week.'),
  (4, 3, 4,  37, 'Excellent teacher. She has few free places, so we waited three weeks to start.'),
  (4, 6, 5,  63, 'I can hear every lesson and I see what she marked afterwards. I feel part of it.'),
  -- Bayt Al-Quran Academy
  (5, 5, 5,   6, 'Perfect for a five-year-old. The lessons are short and the teacher keeps him interested.'),
  (5, 8, 4,  18, 'A gentle start. My daughter now joins her letters without help.'),
  (5, 1, 5,  30, 'The practice task is small enough that she does it on her own before school.'),
  (5, 7, 4,  49, 'Kind teachers and good value. It is for beginners, so we will need to move on next year.'),
  -- Ustadh Hamza
  (6, 3, 5,   4, 'My teenager could read but made the same tajweed mistakes for years. Ustadh Hamza fixed two of them in a month.'),
  (6, 6, 5,  15, 'He speaks to teenagers with respect, and my son responds to that.'),
  (6, 2, 4,  29, 'Very knowledgeable. The lessons move quickly, so it suits children who can already read.');

insert into public.marketplace_reviews (org_id, student_id, parent_id, rating, body, created_at)
select pg_temp.demo_id(org), pg_temp.demo_id(220 + family), pg_temp.demo_id(120 + family),
       rating, body, now() - make_interval(days => days_ago, hours => family)
from showcase_reviews
on conflict (org_id, student_id, parent_id) do nothing;

commit;
