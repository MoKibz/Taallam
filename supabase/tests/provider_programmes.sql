begin;
create function pg_temp.id(n integer) returns uuid language sql immutable as $$
 select ('00000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid
$$;
create function pg_temp.check_offer(ok boolean,why text) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'Programme check failed: %',why; end if; end $$;
create function pg_temp.refused(query text) returns boolean language plpgsql as $$
begin execute query; return false; exception when raise_exception or insufficient_privilege or check_violation then return true; end $$;
insert into public.organisations(id,name,kind,country) values(pg_temp.id(990),'Other school','madrasa','GB');
insert into private.provider_programmes(id,org_id,title,lesson_details,rate_minor,currency,position,active)
values(pg_temp.id(991),pg_temp.id(990),'Other offer','',1000,'GBP',0,true);
set local role authenticated;
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000101","role":"authenticated"}';
select pg_temp.check_offer((select jsonb_array_length(programmes)=2 from public.my_provider_profile()),'seed programmes');
select pg_temp.check_offer(pg_temp.refused($q$select public.save_provider_profile_v2('School',1000,'GBP','','',null,true,null,
 '[{"id":"00000000-0000-4000-8000-000000000991","title":"Other","rate_minor":100,"currency":"GBP"}]')$q$),'cannot take other school programme');
select public.save_provider_profile_v2('School',1000,'GBP','','',null,true,'https://school.example.org/logo.png',
 '[{"id":"00000000-0000-4000-8000-000000000951","title":"Summer","rate_minor":1900,"currency":"GBP"}]');
select pg_temp.check_offer(pg_temp.refused($q$select public.save_provider_profile_v2('School',1,'GBP','','',null,true,'data:image/png,abc','[]')$q$),'invalid logo');
select pg_temp.check_offer((select rate_minor=1000 and programmes->0->>'title'='Summer' and jsonb_array_length(programmes)=1 and photo_url like 'https:%' from public.my_provider_profile()),'one valid photo/programme; invalid edit rolled back');
select public.save_provider_profile('School updated',1100,'GBP','','',null,true);
select pg_temp.check_offer((select photo_url is not null and jsonb_array_length(programmes)=1 from public.my_provider_profile()),'legacy save preserves identity and programmes');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000104","role":"authenticated"}';
select pg_temp.check_offer(pg_temp.refused($q$select public.save_provider_profile_v2('Teacher',1000,'GBP','','',null,false,null,
 '[{"title":"Invalid","rate_minor":1000,"currency":"GBP"}]')$q$),'individual cannot add school programmes');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000105","role":"authenticated"}';
select pg_temp.check_offer((select programmes->0->>'currency'='GBP' from public.browse_provider_profiles() where kind='madrasa'),'student browses programmes');
select pg_temp.check_offer(pg_temp.refused('select public.request_marketplace_programme(pg_temp.id(205),pg_temp.id(1),pg_temp.id(951))'),'student cannot join');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_offer(pg_temp.refused('select public.request_marketplace_programme(pg_temp.id(205),pg_temp.id(1),pg_temp.id(952))'),'retired programme unavailable');
select pg_temp.check_offer(pg_temp.refused('select public.request_marketplace_programme(pg_temp.id(205),pg_temp.id(2),pg_temp.id(951))'),'wrong organisation excluded');
select public.request_marketplace_programme(pg_temp.id(205),pg_temp.id(1),pg_temp.id(951)) as req \gset
select pg_temp.check_offer(public.request_marketplace_programme(pg_temp.id(205),pg_temp.id(1),pg_temp.id(951))=:'req','same request id on retry');
select pg_temp.check_offer(pg_temp.refused('select public.request_marketplace_join(pg_temp.id(205),pg_temp.id(1))'),'cannot switch pending offer silently');
select public.request_marketplace_join(pg_temp.id(205),pg_temp.id(2)) as base_req \gset
select pg_temp.check_offer((select rate_minor=3200 and currency='GBP' and programme_title is null from public.my_marketplace_requests(pg_temp.id(205)) where id=:'base_req'),'base price captured');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000101","role":"authenticated"}';
select public.save_provider_profile_v2('School',2000,'GBP','','',null,true,null,
 '[{"id":"00000000-0000-4000-8000-000000000951","title":"Autumn","rate_minor":3900,"currency":"USD"}]');
select pg_temp.check_offer((select programme_title='Summer' and rate_minor=1900 and currency='GBP' from public.marketplace_requests_for_org() where id=:'req'),'staff inbox preserves quote');
select public.save_provider_profile_v2('School',2000,'GBP','','',null,true,null,'[]');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_offer(public.request_marketplace_programme(pg_temp.id(205),pg_temp.id(1),pg_temp.id(951))=:'req','retry honours original retired offer');
select pg_temp.check_offer((select programme_title='Summer' and rate_minor=1900 and currency='GBP' from public.my_marketplace_requests(pg_temp.id(205)) where id=:'req'),'parent sees original quote');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select public.review_marketplace_request(:'req',pg_temp.id(102),true);
rollback;
