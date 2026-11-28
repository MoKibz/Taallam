-- Transaction-only fixture using a seeded pupil in the local test stack.
begin;
insert into public.sessions(id,student_id,teacher_id,org_id,mode,track,attendance)
values('face0000-0000-4000-8000-000000000001','00000000-0000-4000-8000-000000000201',
       '00000000-0000-4000-8000-000000000102','00000000-0000-4000-8000-000000000001',
       'online','reading','present');
do $$
declare lesson constant uuid := 'face0000-0000-4000-8000-000000000001';
        operation uuid; jobs integer;
begin
  if has_function_privilege('authenticated','public.reserve_media_open(uuid)','execute')
     or has_function_privilege('anon','public.claim_media_closures(uuid)','execute') then
    raise exception 'Media administration must be service-only';
  end if;
  operation := public.reserve_media_open(lesson);
  if operation is null then raise exception 'Expected reservation on the live lesson'; end if;
  update public.sessions set ended_at=now() where id=lesson;
  if public.reserve_media_open(lesson) is not null then raise exception 'Closed lesson accepted reservation'; end if;
  select count(*) into jobs from public.claim_media_closures(lesson);
  if jobs<>0 then raise exception 'Close must wait for the in-flight open'; end if;
  if public.finish_media_open(lesson,operation) then raise exception 'Late token issuance after closing'; end if;
  select count(*) into jobs from public.claim_media_closures(lesson);
  if jobs<>1 then raise exception 'Closure job missing'; end if;
  select count(*) into jobs from public.claim_media_closures(lesson);
  if jobs<>0 then raise exception 'Active job was claimed twice'; end if;
  -- Simulate a failed worker's lease expiring in this isolated transaction.
  update private.media_closures set next_attempt=now() where session_id=lesson;
  select count(*) into jobs from public.claim_media_closures(lesson);
  if jobs<>1 then raise exception 'A crashed worker lost its job'; end if;
  perform public.ack_media_close(lesson);
  perform public.ack_media_close(lesson);
  if exists(select from private.media_closures where session_id=lesson) then raise exception 'Acknowledged job remained'; end if;
end $$;
rollback;
