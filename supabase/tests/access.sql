-- Run after a seed reset, either with supabase test db or psql -v ON_ERROR_STOP=1.
-- All changes, including teacher transfer and read receipts, are rolled back.
begin;

create function pg_temp.demo_id(n integer) returns uuid
language sql immutable strict as $$
  select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid
$$;

create function pg_temp.check_access(passed boolean, description text) returns text
language plpgsql as $$
begin
  if passed is distinct from true then raise exception 'Failed: %', description; end if;
  return 'ok - ' || description;
end
$$;

create function pg_temp.write_denied(command text) returns boolean
language plpgsql as $$
declare affected integer;
begin
  execute command;
  get diagnostics affected = row_count;
  return affected = 0;
exception when insufficient_privilege then return true;
end
$$;

select '1..17';

insert into public.parent_messages
  (id, student_id, session_id, language, body, status, approved_by, sent_at)
values
  (pg_temp.demo_id(701), pg_temp.demo_id(201), pg_temp.demo_id(401), 'en',
   'Review before sending.', 'draft', null, null),
  (pg_temp.demo_id(702), pg_temp.demo_id(201), pg_temp.demo_id(402), 'en',
   'Your reading task is ready.', 'sent', pg_temp.demo_id(102), now());

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000101","role":"authenticated"}';
select pg_temp.check_access((select count(*) = 3 from public.students), 'madrasa admin sees three assigned students');

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select pg_temp.check_access((select count(*) = 3 from public.students), 'assigned teacher sees all three pupils');
select pg_temp.check_access((select count(distinct session_id) = 3 from public.marks
  where student_id = pg_temp.demo_id(201) and word_id = '86:4:6'), 'Ahmed has the same word marked in three lessons');

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000104","role":"authenticated"}';
select pg_temp.check_access(not exists(select from public.students) and not exists(select from public.marks),
  'outside teacher cannot see the pupils or marks');

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000105","role":"authenticated"}';
select pg_temp.check_access((select array_agg(id) = array[pg_temp.demo_id(201)] from public.students),
  'student sees own pupil profile');
select pg_temp.check_access(not exists(select from public.tasks where student_id <> pg_temp.demo_id(201))
  and not exists(select from public.parent_messages), 'student cannot see sibling tasks or parent messages');
do $$ begin perform public.mark_task_read(pg_temp.demo_id(601)); end $$;
select pg_temp.check_access((select self_read_at is not null from public.tasks where id = pg_temp.demo_id(601)),
  'student can log reading their own task');
select pg_temp.check_access(pg_temp.write_denied($cmd$
  update public.tasks set status = 'done' where id = pg_temp.demo_id(601)
$cmd$), 'student cannot grade their own work');

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_access((select array_agg(id order by id) = array[pg_temp.demo_id(201),pg_temp.demo_id(205)] from public.students),
  'Ahmed’s parent sees only Ahmed and Safa');
select pg_temp.check_access((select array_agg(id order by id) = array[pg_temp.demo_id(702), pg_temp.demo_id(712)] from public.parent_messages),
  'guardian sees the sent update only');
select pg_temp.check_access(pg_temp.write_denied($cmd$
  update public.marks set type = 'stop' where id = pg_temp.demo_id(501)
$cmd$), 'guardian cannot change a mark');

-- The guardian requests departure and the responsible teacher confirms it
-- before this cross-organisation transfer.
select public.request_enrolment_leave(pg_temp.demo_id(201));
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select public.confirm_enrolment_leave((select id from public.enrolments where student_id=pg_temp.demo_id(201) and status='leave_requested'));
reset role;
insert into public.assignments (student_id, teacher_id, org_id, started_at)
values (pg_temp.demo_id(201), pg_temp.demo_id(104), pg_temp.demo_id(2), now());

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select pg_temp.check_access(not exists(select from public.students where id = pg_temp.demo_id(201))
  and not exists(select from public.marks where student_id = pg_temp.demo_id(201)),
  'former teacher loses the transferred pupil and marks');

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000101","role":"authenticated"}';
select pg_temp.check_access(not exists(select from public.students where id = pg_temp.demo_id(201)),
  'old organisation admin loses access on cross-organisation transfer');

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000104","role":"authenticated"}';
select pg_temp.check_access((select array_agg(id) = array[pg_temp.demo_id(201)] from public.students),
  'new teacher sees the same pupil ID');
select pg_temp.check_access((select count(*) = 5 and count(distinct mode) = 2 from public.sessions)
  and (select count(*) = 8 from public.marks), 'new teacher sees historical online and in-person lessons and marks');
select pg_temp.check_access((select self_read_at is not null from public.tasks where id = pg_temp.demo_id(601)),
  'new teacher sees the original task and read receipt');

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_access((select count(*) = 8 from public.marks) and
  (select array_agg(id order by id) = array[pg_temp.demo_id(702), pg_temp.demo_id(712)] from public.parent_messages),
  'guardian retains access to marks and the sent message after the transfer');

rollback;
