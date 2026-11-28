-- A failed Auth operation must not consume a parent's one-use device code.
-- A lease serializes simultaneous redemption and expires after a function crash.
create table private.device_code_leases (
  digest text primary key references private.invites(digest) on delete cascade,
  operation uuid not null unique default gen_random_uuid(),
  expires_at timestamptz not null default clock_timestamp() + interval '60 seconds'
);
revoke all on private.device_code_leases from public, anon, authenticated;

create function public.reserve_device_code(p_code text)
returns table(operation uuid, student_id uuid, profile_id uuid)
language plpgsql security definer set search_path='' as $$
declare invitation private.invites; lease uuid;
begin
  select * into invitation from private.invites i
  where i.kind='device' and i.digest=encode(extensions.digest(upper(trim(p_code)),'sha256'),'hex')
    and i.used_at is null and i.expires_at>clock_timestamp() for update;
  if not found then return; end if;
  delete from private.device_code_leases l where l.digest=invitation.digest and l.expires_at<=clock_timestamp();
  insert into private.device_code_leases(digest) values(invitation.digest)
    on conflict (digest) do nothing returning device_code_leases.operation into lease;
  if lease is null then return; end if;
  return query select lease,s.id,s.profile_id from public.students s where s.id=invitation.student_id;
end $$;

create function public.finish_device_code(p_operation uuid) returns boolean
language plpgsql security definer set search_path='' as $$
declare target text;
begin
  select l.digest into target from private.device_code_leases l
  join private.invites i on i.digest=l.digest
  where l.operation=p_operation and l.expires_at>clock_timestamp()
    and i.kind='device' and i.used_at is null and i.expires_at>clock_timestamp()
  for update of i,l;
  if not found then return false; end if;
  update private.invites set used_at=clock_timestamp() where digest=target;
  delete from private.device_code_leases where digest=target;
  return true;
end $$;

create function public.release_device_code(p_operation uuid) returns void
language sql security definer set search_path='' as $$
  delete from private.device_code_leases where operation=p_operation
$$;

-- Retire the old consume-first endpoint; only the new protocol may redeem.
revoke all on function public.redeem_device_code(text) from public,anon,authenticated,service_role;
revoke all on function public.reserve_device_code(text), public.finish_device_code(uuid), public.release_device_code(uuid)
  from public,anon,authenticated;
grant execute on function public.reserve_device_code(text), public.finish_device_code(uuid), public.release_device_code(uuid)
  to service_role;
