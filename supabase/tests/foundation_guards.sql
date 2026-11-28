-- Run after seed reset against the isolated local database. All fixtures roll back.
begin;
create function pg_temp.id(n integer) returns uuid language sql immutable strict as $$
  select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid
$$;
create function pg_temp.check_result(ok boolean, label text) returns text language plpgsql as $$
begin
  if ok is distinct from true then raise exception 'Failed: %', label; end if;
  return 'ok - ' || label;
end $$;
insert into public.notes (student_id, author_id, kind, body)
values (pg_temp.id(201), pg_temp.id(102), 'general', 'Fictional pupil note');
insert into public.know_items (student_id, label, status)
values (pg_temp.id(201), 'Fictional learning item', 'know');
insert into public.attendance_edits (session_id, student_id, edited_by, previous, replacement)
values (pg_temp.id(401), pg_temp.id(201), pg_temp.id(102), 'present', 'late');
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000105","role":"authenticated"}';
select pg_temp.check_result(not exists(select from public.notes) and not exists(select from public.know_items)
  and not exists(select from public.attendance_edits), 'pupil cannot read adult-only records');
select pg_temp.check_result(exists(select from public.marks) and exists(select from public.tasks)
  and exists(select from public.sessions), 'pupil retains marks, tasks and lesson access');
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_result(exists(select from public.notes) and exists(select from public.know_items)
  and exists(select from public.attendance_edits), 'guardian retains adult record access');
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select pg_temp.check_result(exists(select from public.notes) and exists(select from public.know_items)
  and exists(select from public.attendance_edits), 'assigned teacher retains adult record access');
reset role;
insert into public.sessions (id, student_id, teacher_id, org_id, mode, track, attendance)
values (pg_temp.id(990), pg_temp.id(201), pg_temp.id(102), pg_temp.id(1), 'online', 'reading', null);
do $$ begin
  begin
    update public.assignments set ended_at=now() where id=pg_temp.id(301);
    raise exception 'Assignment unexpectedly closed during lesson';
  exception when raise_exception then
    if sqlerrm <> 'End the current lesson first' then raise; end if;
  end;
end $$;
select pg_temp.check_result((select ended_at is null from public.assignments where id=pg_temp.id(301)),
  'open lesson prevents assignment closure');
update public.sessions set ended_at=now() where id=pg_temp.id(990);
update public.assignments set ended_at=now() where id=pg_temp.id(301);
select pg_temp.check_result((select ended_at is not null from public.assignments where id=pg_temp.id(301)),
  'ended lesson permits assignment closure');
rollback;
