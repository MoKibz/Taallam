-- Only a verified invite recipient can see the prefill or save a partial form.
create table private.family_signup_drafts (
  id uuid primary key default gen_random_uuid(),
  invite_digest text not null references private.invites(digest) on delete cascade,
  account_id uuid not null references auth.users(id) on delete cascade,
  student_name text check (length(student_name) <= 200),
  guardian_name text check (length(guardian_name) <= 200),
  guardian_phone text check (length(guardian_phone) <= 40),
  language text check (language in ('en','ur','ar')),
  version integer not null default 1,
  updated_at timestamptz not null default clock_timestamp(),
  unique (invite_digest, account_id)
);
create index family_signup_resume on private.family_signup_drafts(account_id, updated_at desc);
create table private.guardian_contacts (
  parent_id uuid primary key references public.profiles(id) on delete cascade,
  phone text not null check (length(phone) between 1 and 40)
);
revoke all on private.family_signup_drafts, private.guardian_contacts from public, anon, authenticated;
alter table private.invites
  add column signup_completed_by uuid references auth.users(id),
  add column signup_receipt_id uuid unique;

create function private.signup_email() returns text
language plpgsql stable security definer set search_path='' as $$
declare email text;
begin
  select lower(u.email) into email from auth.users u
  where u.id=auth.uid() and u.email_confirmed_at is not null
    and not exists (select from public.profiles p where p.id=u.id and p.role <> 'parent');
  if email is null then raise exception 'Invitation unavailable'; end if;
  return email;
end $$;

create function private.signup_state(d private.family_signup_drafts, track text) returns jsonb
language sql immutable set search_path='' as $$
  select jsonb_build_object(
    'status','draft','draft_id',d.id,'version',d.version,
    'student_name',d.student_name,'track',track,'guardian_name',d.guardian_name,
    'guardian_phone',d.guardian_phone,'language',d.language)
$$;

-- Preserve the existing staff/family RPC signatures and single-use semantics.
-- Both submissions call the same enrollment code under the invitation's row lock.
create function private.accept_invitation_digest(
  p_digest text, p_name text, p_language text, p_consent boolean
) returns void language plpgsql security definer set search_path='' as $$
declare invitation private.invites; email text; needed text;
begin
  select lower(u.email) into strict email from auth.users u
    where u.id=auth.uid() and u.email_confirmed_at is not null;
  select * into strict invitation from private.invites where digest=p_digest
    and recipient=email and kind in ('staff','family') and used_at is null and expires_at>now() for update;
  needed:=case when invitation.kind='staff' then 'teacher' else 'parent' end;
  if invitation.kind='family' and p_consent is not true then raise exception 'Guardian consent required'; end if;
  if nullif(trim(p_name),'') is null or p_language is null or p_language not in ('en','ur','ar') then
    raise exception 'Name and language required';
  end if;
  insert into public.profiles(id,role,full_name,language,org_id)
    values(auth.uid(),needed,trim(p_name),p_language,case when needed='teacher' then invitation.org_id end)
    on conflict(id) do nothing;
  if not exists(select from public.profiles where id=auth.uid() and role=needed
    and (needed='parent' or org_id=invitation.org_id)) then raise exception 'Account cannot accept this invitation'; end if;
  if needed='parent' then
    insert into public.guardians(student_id,parent_id,consent_at) values(invitation.student_id,auth.uid(),now());
    insert into public.assignments(student_id,teacher_id,org_id) values(invitation.student_id,invitation.teacher_id,invitation.org_id);
  end if;
  update private.invites set used_at=now(),
    signup_completed_by=case when needed='parent' then auth.uid() end,
    signup_receipt_id=(select d.id from private.family_signup_drafts d
      where d.invite_digest=invitation.digest and d.account_id=auth.uid())
    where digest=invitation.digest;
exception when no_data_found then raise exception 'Invitation unavailable';
end $$;

create or replace function public.accept_invitation(p_code text,p_name text,p_language text,p_consent boolean)
returns void language sql security definer set search_path='' as $$
  select private.accept_invitation_digest(encode(extensions.digest(trim(p_code),'sha256'),'hex'),p_name,p_language,p_consent)
$$;

-- A transfer or an older client can consume a link while a form is open.
-- Clear all its drafts; only a successful family enrollment creates a receipt.
create function private.discard_used_signup() returns trigger language plpgsql security definer set search_path='' as $$
begin
  delete from private.family_signup_drafts where invite_digest=new.digest;
  return new;
end $$;
create trigger close_signup after update of used_at on private.invites for each row
when (new.kind='family' and old.used_at is null and new.used_at is not null)
execute function private.discard_used_signup();

create function public.family_signup_open(p_code text default null) returns jsonb
language plpgsql security definer set search_path='' as $$
declare email text:=private.signup_email(); target text; invitation private.invites; d private.family_signup_drafts; pupil public.students;
begin
  if p_code is null then
    select i.digest into target from private.family_signup_drafts saved
      join private.invites i on i.digest=saved.invite_digest
      where saved.account_id=auth.uid() and i.recipient=email and i.kind='family'
        and i.used_at is null and i.expires_at>now()
      order by saved.updated_at desc,saved.id limit 1;
    if target is null then return '{"status":"none"}'; end if;
  else
    target:=encode(extensions.digest(trim(p_code),'sha256'),'hex');
  end if;
  select * into invitation from private.invites where digest=target and kind='family' and recipient=email for update;
  if not found then raise exception 'Invitation unavailable'; end if;
  if invitation.used_at is not null and invitation.signup_completed_by=auth.uid() then return '{"status":"completed"}'; end if;
  if invitation.used_at is not null or invitation.expires_at<=now() then raise exception 'Invitation unavailable'; end if;
  select * into strict pupil from public.students where id=invitation.student_id;
  insert into private.family_signup_drafts(invite_digest,account_id,student_name,guardian_name,guardian_phone,language)
    select target,auth.uid(),pupil.full_name,p.full_name,c.phone,coalesce(p.language,'en')
    from (select auth.uid() as id) caller
    left join public.profiles p on p.id=caller.id
    left join private.guardian_contacts c on c.parent_id=caller.id
    on conflict(invite_digest,account_id) do nothing;
  select * into strict d from private.family_signup_drafts where invite_digest=target and account_id=auth.uid();
  return private.signup_state(d,pupil.track);
end $$;

-- Resolve the authenticated owner first, then serialize edits and finalization on
-- the same invitation row used by the legacy acceptance and transfer functions.
create function private.signup_invitation(p_draft uuid) returns private.invites
language plpgsql security definer set search_path='' as $$
declare email text:=private.signup_email(); invitation private.invites; target text;
begin
  select d.invite_digest into target from private.family_signup_drafts d where d.id=p_draft and d.account_id=auth.uid();
  if target is null then
    select i.digest into target from private.invites i where i.signup_receipt_id=p_draft and i.signup_completed_by=auth.uid();
  end if;
  select * into invitation from private.invites where digest=target and kind='family' and recipient=email for update;
  if not found then raise exception 'Invitation unavailable'; end if;
  if invitation.used_at is not null then
    if invitation.signup_completed_by=auth.uid() and invitation.signup_receipt_id=p_draft then return invitation; end if;
    raise exception 'Invitation unavailable';
  end if;
  if invitation.expires_at<=now() then raise exception 'Invitation unavailable'; end if;
  return invitation;
end $$;

create function public.family_signup_save(p_draft uuid,p_version integer,p_student_name text,
  p_guardian_name text,p_guardian_phone text,p_language text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare invitation private.invites:=private.signup_invitation(p_draft); d private.family_signup_drafts;
begin
  if invitation.used_at is not null then return '{"status":"completed"}'; end if;
  update private.family_signup_drafts set student_name=nullif(trim(p_student_name),''),
    guardian_name=nullif(trim(p_guardian_name),''),guardian_phone=nullif(trim(p_guardian_phone),''),
    language=nullif(trim(p_language),''),updated_at=clock_timestamp(),version=version+1
    where id=p_draft and account_id=auth.uid() and version=p_version returning * into d;
  if not found then raise exception 'Draft changed; reopen it'; end if;
  return private.signup_state(d,(select track from public.students where id=invitation.student_id));
end $$;

create function public.family_signup_finish(p_draft uuid,p_version integer,p_consent boolean) returns jsonb
language plpgsql security definer set search_path='' as $$
declare invitation private.invites:=private.signup_invitation(p_draft); d private.family_signup_drafts;
begin
  if invitation.used_at is not null then return '{"status":"completed"}'; end if;
  select * into d from private.family_signup_drafts where id=p_draft and version=p_version and account_id=auth.uid();
  if not found then raise exception 'Draft changed; reopen it'; end if;
  if d.student_name is null then raise exception 'Pupil name required'; end if;
  perform private.accept_invitation_digest(invitation.digest,d.guardian_name,d.language,p_consent);
  update public.students set full_name=d.student_name where id=invitation.student_id;
  update public.profiles set full_name=d.guardian_name,language=d.language where id=auth.uid() and role='parent';
  if d.guardian_phone is null then
    delete from private.guardian_contacts where parent_id=auth.uid();
  else
    insert into private.guardian_contacts(parent_id,phone) values(auth.uid(),d.guardian_phone)
      on conflict(parent_id) do update set phone=excluded.phone;
  end if;
  return '{"status":"completed"}';
end $$;

revoke all on function private.signup_email(),private.signup_state(private.family_signup_drafts,text),
  private.accept_invitation_digest(text,text,text,boolean),private.discard_used_signup(),
  private.signup_invitation(uuid) from public,anon,authenticated;
revoke all on function public.family_signup_open(text),public.family_signup_save(uuid,integer,text,text,text,text),
  public.family_signup_finish(uuid,integer,boolean) from public,anon;
grant execute on function public.family_signup_open(text),public.family_signup_save(uuid,integer,text,text,text,text),
  public.family_signup_finish(uuid,integer,boolean) to authenticated;
