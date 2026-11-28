begin;
create function pg_temp.check_profile(ok boolean,why text) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'Provider check failed: %',why; end if; end $$;
create function pg_temp.refused(query text) returns boolean language plpgsql as $$
begin execute query; return false; exception when raise_exception or insufficient_privilege or check_violation then return true;end $$;
set local role authenticated;
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000104","role":"authenticated"}';
select pg_temp.check_profile((select published and verified and video_url='demo:reading' from public.my_provider_profile()),'seeded individual');
select public.save_provider_profile('Part time',2900,'GBP','Four lessons','New certificate','https://media.example.org/sample.mp4',false);
select pg_temp.check_profile((select not published and not verified and rate_minor=2900 from public.my_provider_profile()),'individual draft');
select pg_temp.check_profile(pg_temp.refused($q$select public.save_provider_profile('Part time',2900,'GBP','Four lessons','New certificate',null,true)$q$),'changed qualification requires approval');
select pg_temp.check_profile(pg_temp.refused($q$select public.set_individual_provider_approval('00000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000104','New certificate',true)$q$),'provider cannot self-approve');
select pg_temp.check_profile(pg_temp.refused($q$select public.save_provider_profile('Draft',0,'GBP','','','http://example.org/video.mp4',false)$q$),'insecure video rejected');
set local role service_role;
select public.set_individual_provider_approval('00000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000104','New certificate',true);
set local role authenticated;
select public.save_provider_profile('Part time',2900,'GBP','Four lessons','New certificate',null,true);
select pg_temp.check_profile((select published and verified from public.my_provider_profile()),'approved publication');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000101","role":"authenticated"}';
select public.save_provider_profile('School programme',1500,'GBP','Weekly','Madrasa vetted','demo:revision',true);
select pg_temp.check_profile((select published and kind='madrasa' and rate_minor=1500 from public.my_provider_profile()),'school admin edits own listing');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select pg_temp.check_profile(not exists(select from public.my_provider_profile()),'ordinary school teacher cannot edit school');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_profile(pg_temp.refused($q$select public.save_provider_profile('School',10,'GBP','','',null,true)$q$),'family cannot change listings');
rollback;
