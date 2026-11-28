create function public.send_parent_update(p_message uuid,p_language text,p_body text,p_simple text) returns void
language plpgsql security definer set search_path='' as $$
declare msg public.parent_messages;
begin
 select * into msg from public.parent_messages where id=p_message for update;
 if not found or not private.teaches(msg.student_id) then raise exception 'Update unavailable';end if;
 if msg.status='sent' then return;end if;
 if p_language not in ('en','ar','ur') or nullif(trim(p_body),'') is null then raise exception 'Please review the update';end if;
 update public.parent_messages set language=p_language,body=p_body,body_simple=nullif(trim(p_simple),''),status='approved',approved_by=auth.uid() where id=msg.id;
 update public.parent_messages set sent_at=now(),status='sent' where id=msg.id;
end $$;
create table private.reading_clock(student_id uuid primary key references public.students,device uuid not null, last_seen timestamptz not null);
create table private.reading_days(student_id uuid references public.students, day date, seconds int not null,primary key(student_id,day));
create function public.record_reading(p_device uuid,p_state text) returns void language plpgsql security definer set search_path='' as $$
declare pupil uuid; previous private.reading_clock; elapsed int;
begin
 select id into pupil from public.students where profile_id=auth.uid() for update;
 if pupil is null then return;end if;
 if p_state='start' then
 insert into private.reading_clock values(pupil,p_device,now()) on conflict(student_id) do update set device=excluded.device,last_seen=excluded.last_seen;
 elsif p_state in ('tick','stop') then
 select * into previous from private.reading_clock where student_id=pupil and device=p_device for update;
 if not found then return;end if;
 elapsed:=floor(extract(epoch from now()-previous.last_seen));
 if elapsed between 1 and 90 then
 insert into private.reading_days values(pupil,current_date,elapsed) on conflict(student_id,day) do update set seconds=private.reading_days.seconds+excluded.seconds;
 end if;
 if p_state='stop' then delete from private.reading_clock where student_id=pupil;else update private.reading_clock set last_seen=now() where student_id=pupil;end if;
 end if;
end $$;
create function public.weekly_read_seconds(p_student uuid) returns integer stable language sql security definer set search_path='' as $$
 select coalesce(sum(seconds),0)::int from private.reading_days where student_id=p_student and private.can_view(p_student) and day between current_date-6 and current_date
$$;
revoke all on function public.send_parent_update(uuid,text,text,text),public.record_reading(uuid,text),public.weekly_read_seconds(uuid) from public,anon;
grant execute on function public.send_parent_update(uuid,text,text,text),public.record_reading(uuid,text),public.weekly_read_seconds(uuid) to authenticated;
