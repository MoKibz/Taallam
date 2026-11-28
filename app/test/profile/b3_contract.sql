-- Run against the local seeded database.
begin;
create function pg_temp.test_id(n integer) returns uuid language sql immutable as $$
  select ('00000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid
$$;
create function pg_temp.verify(ok boolean, label text) returns void language plpgsql as $$
begin
 if ok is distinct from true then raise exception 'Check failed: %',label; end if;
end $$;

insert into public.sessions(id,student_id,teacher_id,org_id,mode,track,joined_at,from_word,to_word)
values(pg_temp.test_id(980),pg_temp.test_id(201),pg_temp.test_id(102),pg_temp.test_id(1),'online','reading',now(),'1:1:1','1:1:2');

set local role authenticated;
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000102';
select pg_temp.verify((select session_count=3 from public.repeated_words where word_id='86:4:6'),'repeated word across three distinct lessons');
select pg_temp.verify((select type='tajweed' from public.repeated_types where student_id=pg_temp.test_id(201)),'Ahmed repeated type');
select pg_temp.verify((select type='forgot' from public.repeated_types where student_id=pg_temp.test_id(202)),'Maryam repeated type');
select pg_temp.verify((select id=pg_temp.test_id(201) from public.needs_help order by repeated_word_count desc limit 1),'Ahmed first');
select public.end_lesson(pg_temp.test_id(980),
  jsonb_build_array(jsonb_build_object('task_id',pg_temp.test_id(601),'status','done')),
  '[{"kind":"reading","from_word":"1:1:1","to_word":"1:1:2","due_date":null}]','Steady pace.');
select public.end_lesson(pg_temp.test_id(980));
select pg_temp.verify((select count(*)=1 from public.tasks where set_in_session=pg_temp.test_id(980)),'one next task after retry');
select pg_temp.verify((select count(*)=1 from public.notes where body='Steady pace.'),'one lesson note');
select pg_temp.verify((select count(*)=1 from public.parent_messages where session_id=pg_temp.test_id(980) and status='draft'),'one unsent draft');
select pg_temp.verify((select attendance='present' and ended_at is not null from public.sessions where id=pg_temp.test_id(980)),'ended and present');
select public.correct_attendance(pg_temp.test_id(980),'present','late');
select public.correct_attendance(pg_temp.test_id(980),'present','late');
select pg_temp.verify((select count(*)=1 from public.attendance_edits where session_id=pg_temp.test_id(980) and previous='present' and replacement='late'),'one audit edit');

set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000108';
select pg_temp.verify(not exists(select from public.parent_messages where session_id=pg_temp.test_id(980)),'draft awaiting approval');

set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000101';
select public.change_teacher(pg_temp.test_id(301),pg_temp.test_id(103));
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000102';
select pg_temp.verify(not exists(select from public.marks where student_id=pg_temp.test_id(201)),'former teacher access ended');
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000103';
select pg_temp.verify((select count(*)=8 from public.marks where student_id=pg_temp.test_id(201)),'new teacher sees all historical marks');

rollback;
