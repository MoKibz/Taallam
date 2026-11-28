begin;
insert into auth.sessions(id,user_id) values
  ('ef000000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000105'),
  ('ef000000-0000-4000-8000-000000000002','00000000-0000-4000-8000-000000000108');
set local role authenticated;
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000108","session_id":"ef000000-0000-4000-8000-000000000002"}';
do $$ begin
  begin perform public.register_call_alert_device(repeat('a',64),'development');
  raise exception 'Parent received pupil push registration';
  exception when no_data_found then null; end;
end $$;
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000105","session_id":"ef000000-0000-4000-8000-000000000001"}';
select public.register_call_alert_device(repeat('a',64),'development');
select public.register_call_alert_device(repeat('b',64),'development');
reset role;
insert into public.sessions(id,student_id,teacher_id,org_id,mode,track) values
  ('ef000000-0000-4000-8000-000000000003','00000000-0000-4000-8000-000000000201',
   '00000000-0000-4000-8000-000000000102','00000000-0000-4000-8000-000000000001','online','reading');
do $$
declare job record; retry record;
begin
  if has_function_privilege('authenticated','public.claim_call_alerts()','execute')
     or has_table_privilege('authenticated','private.call_alert_devices','select')
     or has_function_privilege('anon','public.register_call_alert_device(text,text)','execute') then
    raise exception 'Call addresses leaked'; end if;
  select * into strict job from public.claim_call_alerts();
  if job.device_token<>repeat('b',64) or job.session_id<>'ef000000-0000-4000-8000-000000000003' then raise exception 'Wrong target'; end if;
  if exists(select from public.claim_call_alerts()) then raise exception 'Duplicate delivery'; end if;
  update private.call_alert_deliveries set retry_at=now();
  select * into strict retry from public.claim_call_alerts();
  perform public.finish_call_alert(job.claim_id,true);
  if not exists(select from private.call_alert_devices) then raise exception 'Stale acknowledgement removed device'; end if;
  perform public.finish_call_alert(retry.claim_id,false);
  if exists(select from public.claim_call_alerts()) then raise exception 'Acknowledged alert reappeared'; end if;
  delete from private.call_alert_deliveries;
  update public.sessions set joined_at=now() where id=job.session_id;
  if exists(select from public.claim_call_alerts()) then raise exception 'Answered lesson rang'; end if;
  delete from auth.sessions where id='ef000000-0000-4000-8000-000000000001';
  if exists(select from private.call_alert_devices) then raise exception 'Signed out device remained'; end if;
end $$;
rollback;
