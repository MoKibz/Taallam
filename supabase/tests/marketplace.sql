-- Run after a clean seed; all review and assignment changes roll back.
begin;
create function pg_temp.id(n integer) returns uuid language sql immutable strict as $$
 select ('00000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid
$$;
create function pg_temp.verify(ok boolean, why text) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'Marketplace check failed: %',why; end if; end $$;
create function pg_temp.refused(command text) returns boolean language plpgsql as $$
begin execute command; return false; exception when raise_exception or insufficient_privilege then return true; end $$;
insert into private.invites(digest,kind,student_id,teacher_id,org_id,recipient,expires_at)
values (encode(extensions.digest('fictional-transfer-bypass','sha256'),'hex'),'family',pg_temp.id(204),
 pg_temp.id(104),pg_temp.id(2),'ahmed.parent@madrasa.test',now()+interval '1 day');
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000101","role":"authenticated"}';
select public.publish_madrasa_listing('Fictional lessons',1250,'GBP',true);
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.verify(pg_temp.refused($q$select * from public.browse_madrasas(pg_temp.id(201))$q$),'enrolled pupil cannot browse');
select pg_temp.verify(pg_temp.refused($q$select * from public.marketplace_listings$q$),'direct listings blocked');
select pg_temp.verify(pg_temp.refused($q$select public.request_marketplace_join(pg_temp.id(201),pg_temp.id(1))$q$),'enrolled pupil cannot join');
select pg_temp.verify(pg_temp.refused($q$select public.accept_transfer_invite('fictional-transfer-bypass',pg_temp.id(201),pg_temp.id(301))$q$),'transfer invitation cannot bypass open enrolment');
select pg_temp.verify(pg_temp.refused($q$insert into public.join_requests(parent_id,org_id,student_name) values(pg_temp.id(108),pg_temp.id(1),'Fictional')$q$),'legacy request blocked');
select pg_temp.verify(pg_temp.refused($q$select public.create_family_pupil('Fictional New','reading',false)$q$),'explicit consent required');
select public.create_family_pupil('Fictional New','reading',true) as new_pupil \gset
select pg_temp.verify((select count(*)=1 from public.browse_madrasas(:'new_pupil')),'new family can browse');
select pg_temp.verify(pg_temp.refused($q$select public.write_marketplace_review(pg_temp.id(203),pg_temp.id(1),5,'Good')$q$),'non-guardian cannot review');
select public.write_marketplace_review(pg_temp.id(201),pg_temp.id(1),5,'Fictional experience');
select pg_temp.verify((select count(*)=1 from public.marketplace_reviews_for(:'new_pupil',pg_temp.id(1))),'verified review visible to eligible pupil');
select public.request_enrolment_leave(pg_temp.id(201));
select pg_temp.verify(pg_temp.refused($q$select * from public.browse_madrasas(pg_temp.id(201))$q$),'pending leave blocks browsing');
select public.stop_student_lessons(pg_temp.id(201));
select pg_temp.verify(pg_temp.refused($q$select * from public.browse_madrasas(pg_temp.id(201))$q$),'safety stop does not close enrolment');
select pg_temp.verify((select count(*)=8 from public.marks where student_id=pg_temp.id(201)),'guardian keeps pupil history after stop');
select id as enrolment from public.enrolments where student_id=pg_temp.id(201) and status='leave_requested' \gset
select pg_temp.verify(pg_temp.refused(format('select public.support_confirm_enrolment_leave(%L)', :'enrolment')),'support route unavailable to parent');
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select pg_temp.verify(not exists(select from public.marks where student_id=pg_temp.id(201)),'teacher loses pupil access immediately');
select pg_temp.verify((select count(*)=1 from public.pending_enrolment_leaves() where enrolment_id=:'enrolment'),'stopped teacher can find pending departure ID');
select public.confirm_enrolment_leave(:'enrolment');
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.verify((select count(*)=1 from public.browse_madrasas(pg_temp.id(201))),'closed enrolment permits browsing');
select public.request_marketplace_join(pg_temp.id(201),pg_temp.id(1)) as request \gset
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select public.review_marketplace_request(:'request',pg_temp.id(102),true);
select pg_temp.verify((select count(*)=8 from public.marks where student_id=pg_temp.id(201)),'re-enrolment preserves history');
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.verify(pg_temp.refused($q$select * from public.browse_madrasas(pg_temp.id(201))$q$),'re-enrolled pupil cannot browse');
select pg_temp.verify((select count(*)=1 from public.browse_madrasas(:'new_pupil')),'eligibility is per pupil');
select pg_temp.verify((select count(*)=1 from public.teacher_choices((select id from public.assignments where student_id=pg_temp.id(201) and ended_at is null)) where teacher_id=pg_temp.id(103)),'parent can choose a teacher in the same organisation');
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000101","role":"authenticated"}';
select public.change_teacher((select id from public.assignments where student_id=pg_temp.id(201) and ended_at is null),pg_temp.id(103));
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select public.request_enrolment_leave(pg_temp.id(201));
select id as next_enrolment from public.enrolments where student_id=pg_temp.id(201) and status='leave_requested' \gset
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select pg_temp.verify(pg_temp.refused(format('select public.confirm_enrolment_leave(%L)', :'next_enrolment')),'former teacher cannot confirm current enrolment');
select pg_temp.verify(not exists(select from public.pending_enrolment_leaves()),'former teacher cannot list pending leaves');
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000103","role":"authenticated"}';
select pg_temp.verify((select count(*)=1 from public.pending_enrolment_leaves() where enrolment_id=:'next_enrolment'),'assigned teacher sees pending leave');
select public.confirm_enrolment_leave(:'next_enrolment');
rollback;
