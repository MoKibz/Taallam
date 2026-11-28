begin;
create function pg_temp.id(n integer) returns uuid language sql immutable as $$
 select ('00000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid
$$;
create function pg_temp.check_family(ok boolean,why text) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'Family marketplace check failed: %',why; end if; end $$;
create function pg_temp.refused(query text) returns boolean language plpgsql as $$
begin execute query; return false; exception when raise_exception or insufficient_privilege then return true; end $$;
set local role anon;
select pg_temp.check_family(pg_temp.refused('select * from public.browse_provider_profiles()'),'anonymous denied');
set local role authenticated;
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select pg_temp.check_family(pg_temp.refused('select * from public.browse_provider_profiles()'),'teacher denied');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000101","role":"authenticated"}';
select pg_temp.check_family(pg_temp.refused('select * from public.browse_provider_profiles()'),'admin denied');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000105","role":"authenticated"}';
select pg_temp.check_family((select count(*)=2 from public.browse_provider_profiles()),'pupil browses both kinds');
select pg_temp.check_family(exists(select from public.provider_profile_reviews(pg_temp.id(1)) where rating=5),'student can read the seeded guardian review');
select public.record_provider_view(pg_temp.id(2));
select public.record_provider_view(pg_temp.id(2));
select pg_temp.check_family(pg_temp.refused('select public.request_marketplace_join(pg_temp.id(205),pg_temp.id(2))'),'pupil cannot join');
select pg_temp.check_family(pg_temp.refused('select public.write_marketplace_review(pg_temp.id(201),pg_temp.id(1),5,''Fine'')'),'pupil cannot review');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_family((select count(*)=2 from public.browse_provider_profiles()),'enrolled family browses');
select pg_temp.check_family(pg_temp.refused('select * from private.provider_profile_views'),'individual viewer identities private');
select public.record_provider_view(pg_temp.id(2));
select public.write_marketplace_review(pg_temp.id(201),pg_temp.id(1),4,'Clear lesson instructions.');
select pg_temp.check_family((select count(*)=1 from public.provider_profile_reviews(pg_temp.id(1)) where rating=4),'published reviews visible');
select pg_temp.check_family(pg_temp.refused('select public.request_marketplace_join(pg_temp.id(201),pg_temp.id(2))'),'enrolled pupil cannot join');
select pg_temp.check_family(pg_temp.refused('select public.request_marketplace_join(pg_temp.id(202),pg_temp.id(2))'),'another family cannot join');
select public.request_marketplace_join(pg_temp.id(205),pg_temp.id(2)) as req \gset
select pg_temp.check_family(public.request_marketplace_join(pg_temp.id(205),pg_temp.id(2))=:'req','retry keeps pending request');
select public.request_marketplace_join(pg_temp.id(205),pg_temp.id(1)) as competing \gset
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000104","role":"authenticated"}';
select pg_temp.check_family((select view_count=2 from public.my_provider_profile()),'count of distinct family accounts');
select pg_temp.check_family(pg_temp.refused(format('select public.review_marketplace_request(%L,pg_temp.id(102),true)',:'req')),'individual must teach own lesson');
set local role service_role;
select public.set_individual_provider_approval(pg_temp.id(2),pg_temp.id(104),'',false);
set local role authenticated;
select pg_temp.check_family(pg_temp.refused(format('select public.review_marketplace_request(%L,pg_temp.id(104),true)',:'req')),'revoked teacher cannot accept pending pupil');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000105","role":"authenticated"}';
select pg_temp.check_family((select count(*)=1 from public.browse_provider_profiles()),'revoked individual hidden');
select pg_temp.check_family(pg_temp.refused('select public.record_provider_view(pg_temp.id(2))'),'unpublished views denied');
select pg_temp.check_family(pg_temp.refused('select * from public.provider_profile_reviews(pg_temp.id(2))'),'unpublished reviews denied');
set local role service_role;
reset role;
select qualifications as checked_qualification from public.marketplace_listings where org_id=pg_temp.id(2) \gset
select public.set_individual_provider_approval(pg_temp.id(2),pg_temp.id(104),:'checked_qualification',true);
set local role authenticated;
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000104","role":"authenticated"}';
select public.save_provider_profile('Teaching',1000,'GBP','Individual lessons',:'checked_qualification','demo:reading',true);
select public.review_marketplace_request(:'req',pg_temp.id(104),true);
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_family(exists(select from public.enrolments where student_id=pg_temp.id(205) and org_id=pg_temp.id(2) and status='active'),'same child assigned to chosen individual');
select pg_temp.check_family(exists(select from public.my_marketplace_requests(pg_temp.id(205)) where id=:'competing' and status='cancelled'),'competing request cancelled');
select public.request_enrolment_leave(pg_temp.id(205));
select pg_temp.check_family(pg_temp.refused('select public.request_marketplace_join(pg_temp.id(205),pg_temp.id(1))'),'pending leave cannot join again');
rollback;
