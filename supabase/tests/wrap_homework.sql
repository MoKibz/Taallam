-- Local seeded, transaction-only checks of the teacher to pupil homework flow.
begin;
create function pg_temp.id(n int) returns uuid language sql immutable as $$
 select ('00000000-0000-4000-8000-'||lpad(n::text,12,'0'))::uuid
$$;
create function pg_temp.check_it(ok boolean) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'Homework assertion failed'; end if; end $$;
insert into public.sessions(id,student_id,teacher_id,org_id,mode,track)
values(pg_temp.id(9604),pg_temp.id(201),pg_temp.id(102),pg_temp.id(1),'in_person','reading');
insert into public.tasks(id,student_id,kind,from_word,to_word,status,set_by)
values(pg_temp.id(9610),pg_temp.id(201),'reading','1:1:1','1:1:2','set',pg_temp.id(102));
set local role authenticated;
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000102';
select public.end_lesson_with_homework(pg_temp.id(9604),'[]','[]','Fixture private note','Practise at home.');
select public.end_lesson_with_homework(pg_temp.id(9604),'[]','[]','Duplicate note','Changed!');
select pg_temp.check_it((select count(*)=1 from public.notes where body='Fixture private note' and teacher_only));
select pg_temp.check_it((select count(*)=1 from public.parent_messages where session_id=pg_temp.id(9604) and body=''));
select pg_temp.check_it((select status='set' from public.tasks where id=pg_temp.id(9610)));
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000108';
select pg_temp.check_it(not exists(select from public.notes where body='Fixture private note'));
do $$begin
 perform public.complete_lesson_homework(pg_temp.id(9604));raise exception 'Parent marked homework complete';
exception when raise_exception then if sqlerrm<>'Homework unavailable' then raise;end if;end$$;
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000105';
select pg_temp.check_it(not exists(select from public.notes where body='Fixture private note'));
select pg_temp.check_it((select homework_instruction='Practise at home.' and homework_completed_at is null from public.sessions where id=pg_temp.id(9604)));
select public.complete_lesson_homework(pg_temp.id(9604));
select pg_temp.check_it((select homework_completed_at is not null from public.sessions where id=pg_temp.id(9604)));
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000101';
select public.change_teacher(pg_temp.id(301),pg_temp.id(103));
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000103';
select pg_temp.check_it(not exists(select from public.notes where body='Fixture private note'));
rollback;
