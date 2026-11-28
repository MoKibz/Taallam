-- An APNs address belongs to one current pupil sign-in. Signing out revokes it.
create table private.call_alert_devices (
  id uuid primary key default gen_random_uuid(),
  token text not null,
  environment text not null check (environment in ('development','production')),
  login_id uuid not null references auth.sessions(id) on delete cascade,
  pupil uuid not null references public.students(id) on delete cascade,
  unique(environment,token)
);
create table private.call_alert_deliveries (
  lesson uuid not null references public.sessions(id) on delete cascade,
  device uuid not null references private.call_alert_devices(id) on delete cascade,
  lease uuid not null default gen_random_uuid(),
  retry_at timestamptz not null,
  primary key(lesson,device)
);
revoke all on private.call_alert_devices, private.call_alert_deliveries from public,anon,authenticated;

create index call_alert_login on private.call_alert_devices(login_id);
create index call_alert_pupil on private.call_alert_devices(pupil);
create index call_alert_lease on private.call_alert_deliveries(lease);

create function public.register_call_alert_device(p_token text, p_environment text) returns void
language plpgsql security definer set search_path='' as $$
declare
  login uuid := (auth.jwt()->>'session_id')::uuid;
  child uuid;
begin
  if p_token is null or length(p_token) not between 32 and 256 or p_token !~ '^[a-f0-9]+$' or length(p_token)%2 <> 0
     or p_environment is null or p_environment not in ('development','production') then
    raise exception 'Invalid notification registration';
  end if;
  select s.id into strict child from public.students s
    join public.profiles p on p.id=s.profile_id and p.role='student'
    join auth.sessions a on a.user_id=p.id and a.id=login
    where p.id=auth.uid() and (a.not_after is null or a.not_after>now()) for update of a;
  -- A native install has one APNs address per app, environment and device.
  delete from private.call_alert_devices where login_id=login and environment=p_environment and token<>p_token;
  insert into private.call_alert_devices(token,environment,login_id,pupil)
    values(p_token,p_environment,login,child)
    on conflict(environment,token) do update set login_id=excluded.login_id,pupil=excluded.pupil;
end $$;

create function public.claim_call_alerts()
returns table(session_id uuid, device_id uuid, claim_id uuid, device_token text, push_environment text)
language sql security definer set search_path='' as $$
  with candidates as (
    select s.id as lesson, d.id as device
    from public.sessions s join private.call_alert_devices d on d.pupil=s.student_id
    join public.students p on p.id=s.student_id
    join auth.sessions l on l.id=d.login_id and l.user_id=p.profile_id
    join public.assignments a on a.student_id=s.student_id and a.teacher_id=s.teacher_id and a.ended_at is null
    left join private.call_alert_deliveries sent on sent.lesson=s.id and sent.device=d.id
    where s.mode='online' and s.ended_at is null and s.joined_at is null
      and s.started_at between now()-interval '60 seconds' and now()
      and (l.not_after is null or l.not_after>now())
      and (sent.device is null or sent.retry_at <= now())
      and exists (select 1 from public.guardians g where g.student_id=s.student_id and g.consent_at is not null)
    order by s.started_at limit 16
  ), claimed as (
    insert into private.call_alert_deliveries as previous(lesson,device,retry_at)
    select c.lesson,c.device,now()+interval '10 seconds' from candidates c
    on conflict(lesson,device) do update set retry_at=excluded.retry_at,lease=gen_random_uuid()
      where previous.retry_at <= now()
    returning lesson,device,lease
  )
  select c.lesson,c.device,c.lease,d.token,d.environment
    from claimed c join private.call_alert_devices d on d.id=c.device
$$;

create function public.finish_call_alert(p_claim uuid,p_invalid boolean) returns void
language plpgsql security definer set search_path='' as $$
declare target uuid;
begin
  update private.call_alert_deliveries set retry_at='infinity'
    where lease=p_claim returning device into target;
  if p_invalid then delete from private.call_alert_devices where id=target; end if;
end $$;
revoke all on function public.register_call_alert_device(text,text) from public,anon;
grant execute on function public.register_call_alert_device(text,text) to authenticated;
revoke all on function public.claim_call_alerts(), public.finish_call_alert(uuid,boolean) from public,anon,authenticated;
grant execute on function public.claim_call_alerts(), public.finish_call_alert(uuid,boolean) to service_role;
