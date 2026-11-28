-- Run immediately after a clean local seed. All changes are rolled back.
begin;
create function pg_temp.id(n integer) returns uuid language sql immutable strict as $$
 select ('00000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid
$$;
create function pg_temp.check_seed(ok boolean, label text) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'Seed check failed: %',label; end if; end $$;
select pg_temp.check_seed(exists(select from public.tasks where student_id=pg_temp.id(201) and kind='reading' and due_date=current_date and status='set'), 'reading due today');
select pg_temp.check_seed((select count(distinct session_id)>=3 from public.marks where student_id=pg_temp.id(201) and word_id='86:4:6'), 'repeated marks');
select pg_temp.check_seed(exists(select from public.notes where student_id=pg_temp.id(201)), 'teacher note');
select pg_temp.check_seed(exists(select from public.parent_messages where student_id=pg_temp.id(201) and status='sent' and approved_by is not null), 'approved and sent update');
select pg_temp.check_seed((select count(distinct kind)=3 from public.tasks where student_id=pg_temp.id(202) and status='set' and kind in ('sabak','sabqi','manzil')), 'three hifz tasks');
select pg_temp.check_seed(exists(select from private.invites where student_id=pg_temp.id(204) and kind='family' and used_at is null and expires_at>now()) and not exists(select from public.guardians where student_id=pg_temp.id(204)) and not exists(select from public.assignments where student_id=pg_temp.id(204)), 'pending invitation without consent or assignment');
select pg_temp.check_seed((select count(*)=2 from public.parent_messages where status='draft'), 'two drafts');
select pg_temp.check_seed((select count(distinct attendance)=2 from public.sessions where id in (pg_temp.id(409),pg_temp.id(410)) and started_at::date=current_date and attendance in ('late','absent')), 'today register');
select pg_temp.check_seed(exists(select from public.scheduled_lessons where id=pg_temp.id(901) and session_id is null and scheduled_at::date=current_date), 'unstarted appointment');
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
insert into public.sessions (id,student_id,teacher_id,org_id,mode,track,attendance)
values (pg_temp.id(991),pg_temp.id(201),pg_temp.id(102),pg_temp.id(1),'online','reading',null);
select pg_temp.check_seed((select session_id=pg_temp.id(991) from public.scheduled_lessons where id=pg_temp.id(901)), 'call links appointment');
rollback;
