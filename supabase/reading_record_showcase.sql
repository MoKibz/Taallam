-- Fictional Ahmed's reading record. Apply only to the local seeded demo.
with sample(n, days_ago, page, from_word, to_word, marked, kind, note) as (
  values
    (1, 28,   1, '1:1:1', '1:4:3', '1:4:1', 'pronunciation', 'Repeat the opening word quietly, then read the whole ayah.'),
    (2, 25,  42, '2:255:1', '2:255:14', '2:255:11', 'stop', 'Practise the phrase again with one steady breath.'),
    (3, 23,  50, '3:8:1', '3:8:10', '3:8:5', 'tajweed', 'Slow down at this word before returning to the full phrase.'),
    (4, 21, 235, '12:4:1', '12:4:13', '12:4:5', 'forgot', 'Start one word earlier and read through without prompting.'),
    (5, 19, 294, '18:10:1', '18:10:14', '18:10:6', 'pronunciation', 'Listen first, repeat the word, then continue the line.'),
    (6, 17, 305, '19:4:1', '19:4:12', '19:4:8', 'stop', 'Try the whole phrase at a comfortable pace.'),
    (7, 15, 440, '36:1:1', '36:3:3', '36:3:2', 'pronunciation', 'Repeat this word on its own before reading the ayah.'),
    (8, 13, 531, '55:13:1', '55:13:4', '55:13:2', 'tajweed', 'Listen to the marked word, then repeat it slowly.'),
    (9, 11, 562, '67:2:1', '67:2:10', '67:2:4', 'forgot', 'Practise recalling the marked word without the prompt.'),
    (10, 9, 582, '78:3:1', '78:3:4', '78:3:3', 'pronunciation', 'Say the marked word clearly before joining it to the next word.'),
    (11, 7, 604, '114:3:1', '114:6:3', '114:3:1', 'tajweed', 'Start at the marked ayah and read to the end of the surah.')
), fixture as (
  select sample.*,
    ('00000000-0000-4000-8000-000000000' || (460 + n))::uuid as lesson_id,
    ('00000000-0000-4000-8000-000000000' || (560 + n))::uuid as mark_id,
    s.id as student_id, t.id as teacher_id, t.org_id,
    (current_date - days_ago + time '17:00')::timestamptz as lesson_start
  from sample
  join public.students s on s.id='00000000-0000-4000-8000-000000000201' and s.full_name='Ahmed'
  join public.profiles t on t.id='00000000-0000-4000-8000-000000000102'
  join auth.users u on u.id=t.id and u.email='amina@madrasa.test'
), new_lessons as (
  insert into public.sessions
    (id, student_id, teacher_id, org_id, mode, track, started_at, ended_at,
     current_page, from_word, to_word, attendance)
  select lesson_id, student_id, teacher_id, org_id, 'in_person', 'reading',
    lesson_start, lesson_start + interval '15 minutes', page, from_word, to_word, 'present'
  from fixture
  on conflict (id) do nothing
  returning id
)
insert into public.marks (id, student_id, session_id, word_id, type, note, created_by, created_at)
select mark_id, student_id, lesson_id, marked, kind, note, teacher_id,
  lesson_start + interval '5 minutes'
from fixture
where lesson_id in (select id from new_lessons)
  or exists (select 1 from public.sessions s where s.id=fixture.lesson_id and s.student_id=fixture.student_id)
on conflict (id) do nothing;
