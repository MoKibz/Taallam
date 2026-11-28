-- A room can be opened only during a live session. A short lease serializes
-- room deletion against in-flight CreateRoom calls, including a worker crash.
create table private.media_openers (
  operation uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.sessions(id) on delete cascade,
  expires_at timestamptz not null default now() + interval '8 seconds'
);
create index media_openers_by_session on private.media_openers(session_id, expires_at);
create table private.media_closures (
  session_id uuid primary key references public.sessions(id) on delete cascade,
  next_attempt timestamptz not null default now()
);
revoke all on private.media_openers, private.media_closures from public, anon, authenticated;

create function private.queue_media_close() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  insert into private.media_closures (session_id) values (new.id) on conflict do nothing;
  return new;
end $$;
create trigger ended_online_room after update of ended_at on public.sessions for each row
  when (old.ended_at is null and new.ended_at is not null and new.mode='online')
  execute function private.queue_media_close();

-- Include sessions whose participant tokens might still be valid at upgrade.
insert into private.media_closures (session_id)
  select id from public.sessions where mode='online' and ended_at > now()-interval '11 minutes';

create function public.reserve_media_open(p_session uuid) returns uuid
language plpgsql security definer set search_path='' as $$
declare operation_id uuid;
begin
  perform 1 from public.sessions where id=p_session and ended_at is null and mode='online' for update;
  if not found then return null; end if;
  insert into private.media_openers(session_id) values(p_session) returning operation into operation_id;
  return operation_id;
end $$;

create function public.finish_media_open(p_session uuid,p_operation uuid) returns boolean
language plpgsql security definer set search_path='' as $$
declare deadline timestamptz;
begin
  delete from private.media_openers where operation=p_operation and session_id=p_session returning expires_at into deadline;
  return found and deadline>clock_timestamp() and exists(select from public.sessions where id=p_session and ended_at is null);
end $$;

create function public.claim_media_closures(p_session uuid default null) returns table(session_id uuid)
language sql volatile security definer set search_path='' as $$
  with ready as (
    select q.session_id from private.media_closures q where q.next_attempt<=now()
      and (p_session is null or q.session_id=p_session)
      and not exists(select from private.media_openers o where o.session_id=q.session_id and o.expires_at>now())
    order by q.next_attempt limit 12 for update of q skip locked
  ) update private.media_closures q set next_attempt=now()+interval '8 seconds'
    from ready where q.session_id=ready.session_id returning q.session_id
$$;

create function public.ack_media_close(p_session uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
  delete from private.media_openers where session_id=p_session and expires_at<=now();
  delete from private.media_closures where session_id=p_session;
end $$;

revoke all on function private.queue_media_close(), public.reserve_media_open(uuid),
  public.finish_media_open(uuid,uuid), public.claim_media_closures(uuid), public.ack_media_close(uuid)
  from public,anon,authenticated;
grant execute on function public.reserve_media_open(uuid), public.finish_media_open(uuid,uuid),
  public.claim_media_closures(uuid), public.ack_media_close(uuid) to service_role;
