-- Local seeded database; exercises exactly the inserts and deletes used by the app.
begin;
select gen_random_uuid() as lesson, gen_random_uuid() as phrase, gen_random_uuid() as single_mark \gset
insert into public.sessions(id,student_id,teacher_id,org_id,mode,track)
values (:'lesson','00000000-0000-4000-8000-000000000201','00000000-0000-4000-8000-000000000102','00000000-0000-4000-8000-000000000001','in_person','reading');
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
insert into public.marks(id,session_id,student_id,created_by,word_id,type,annotation_id,annotation_word_index)
select gen_random_uuid(), :'lesson','00000000-0000-4000-8000-000000000201', auth.uid(),w::public.word_id,'tajweed',:'phrase',i
from (values ('1:1:1',0),('1:1:2',1)) v(w,i);
insert into public.marks(id,session_id,student_id,created_by,word_id,type)
values (:'single_mark',:'lesson','00000000-0000-4000-8000-000000000201',auth.uid(),'1:1:2','stop');
create function pg_temp.assert_count(actual bigint, expected int) returns void language plpgsql as $$
begin if actual <> expected then raise exception 'Expected %, got %',expected,actual; end if; end $$;
select pg_temp.assert_count(count(*),2) from public.marks where session_id=:'lesson' and word_id='1:1:2';
delete from public.marks where session_id=:'lesson' and id in (select id from public.marks where session_id=:'lesson' and annotation_id=:'phrase');
select pg_temp.assert_count(count(*),1) from public.marks where session_id=:'lesson';
select pg_temp.assert_count(count(*),1) from public.marks where id=:'single_mark';
rollback;
