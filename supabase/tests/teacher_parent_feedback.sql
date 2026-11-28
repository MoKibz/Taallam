-- Transaction-only role checks for blank, teacher-authored lesson feedback.
-- Run against the seeded local database after migrations 0025 and 0026.
begin;
create function pg_temp.id(n integer) returns uuid language sql immutable strict as $$
  select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid
$$;
create function pg_temp.check_it(ok boolean, label text) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'Failed: %', label; end if; end $$;
create function pg_temp.denied(command text) returns boolean language plpgsql as $$
begin execute command; return false; exception when others then return true; end $$;

insert into public.sessions(id,student_id,teacher_id,org_id,mode,track)
values(pg_temp.id(9925),pg_temp.id(201),pg_temp.id(102),pg_temp.id(1),'in_person','reading');

set local role authenticated;
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000102';
select public.end_lesson(pg_temp.id(9925),'[]','[]',null);
select pg_temp.check_it((select body='' and coalesce(body_simple,'')='' and status='draft'
  and author_id=pg_temp.id(102) and content_origin='teacher'
  from public.parent_messages where session_id=pg_temp.id(9925)),
  'ending a lesson creates blank feedback owned by its teacher');
select public.save_parent_update_draft(
  (select id from public.parent_messages where session_id=pg_temp.id(9925)),
  'ur','استاد کی لکھی ہوئی رائے۔',null);
select pg_temp.check_it((select body='استاد کی لکھی ہوئی رائے۔' and body_simple is null
  and status='draft' and language='ur' from public.parent_messages where session_id=pg_temp.id(9925)),
  'saving wording does not approve or send it');

-- Other providers, pupils and guardians cannot inspect a draft or hijack it.
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000103';
select pg_temp.check_it(not exists(select from public.parent_messages where session_id=pg_temp.id(9925)),
  'another teacher cannot read this draft');
select pg_temp.check_it(pg_temp.denied(format(
  'select public.save_parent_update_draft(%L,%L,%L,%L)',
  (select id from public.parent_messages where session_id=pg_temp.id(9925)), 'en','Hijack',null)),
  'another teacher cannot save or hijack this draft');
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000105';
select pg_temp.check_it(not exists(select from public.parent_messages where session_id=pg_temp.id(9925)),
  'the pupil cannot read teacher feedback');
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000108';
select pg_temp.check_it(not exists(select from public.parent_messages where session_id=pg_temp.id(9925)),
  'guardian cannot read the unsent draft');

-- Sending fails while there is no consenting guardian and preserves the draft.
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000102';
reset role;
update public.guardians set consent_at=null where student_id=pg_temp.id(201);
set local role authenticated;
select pg_temp.check_it(pg_temp.denied(format(
  'select public.send_parent_update(%L,%L,%L,%L)',
  (select id from public.parent_messages where session_id=pg_temp.id(9925)), 'ur','استاد کی لکھی ہوئی رائے۔',null)),
  'send requires a currently consenting linked guardian');
select pg_temp.check_it((select status='draft' and sent_at is null
  from public.parent_messages where session_id=pg_temp.id(9925)),
  'failed delivery leaves the draft unsent');
reset role;
update public.guardians set consent_at=now() where student_id=pg_temp.id(201);
set local role authenticated;
select public.send_parent_update(
  (select id from public.parent_messages where session_id=pg_temp.id(9925)),
  'ur','استاد کی لکھی ہوئی رائے۔',null);
select pg_temp.check_it((select status='sent' and approved_by=pg_temp.id(102) and sent_at is not null
  from public.parent_messages where session_id=pg_temp.id(9925)),
  'explicit teacher approval records the sent update');
select pg_temp.check_it(pg_temp.denied(format(
  'select public.save_parent_update_draft(%L,%L,%L,%L)',
  (select id from public.parent_messages where session_id=pg_temp.id(9925)), 'en','Overwrite',null)),
  'sent wording cannot be overwritten');

set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000108';
select pg_temp.check_it(exists(select from public.parent_messages where session_id=pg_temp.id(9925)),
  'currently linked consenting guardian can read sent feedback');
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000105';
select pg_temp.check_it(not exists(select from public.parent_messages where session_id=pg_temp.id(9925)),
  'student remains unable to read parent feedback after send');
reset role;
rollback;
