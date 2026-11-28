-- Keep lesson-generated parent_messages compatible with released clients.
-- Teacher-written updates have their own relation and always have no session.
create table public.manual_parent_messages (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students,
  session_id uuid null check (session_id is null),
  author_id uuid not null references public.profiles,
  language text not null,
  requested_language text not null default 'en',
  body text not null,
  body_simple text,
  status text not null default 'draft' check (status in ('draft','approved','sent')),
  approved_by uuid references public.profiles,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  check (status='draft' or approved_by is not null),
  check (status<>'sent' or sent_at is not null)
);
alter table public.manual_parent_messages enable row level security;
revoke all on public.manual_parent_messages from anon, authenticated;
grant select on public.manual_parent_messages to authenticated;
create policy visible_manual_messages on public.manual_parent_messages for select to authenticated using
  (private.administers(student_id)
   or (private.teaches(student_id) and (status='sent' or author_id=auth.uid()))
   or (private.parent_of(student_id) and status='sent'));
alter publication supabase_realtime add table public.manual_parent_messages;

create trigger manual_draft_preference before insert on public.manual_parent_messages
for each row execute function private.set_guardian_language();

create function public.save_manual_parent_update(
  p_message uuid, p_student uuid, p_language text, p_body text, p_simple text
) returns uuid
language plpgsql security definer set search_path=''
as $$
declare existing public.manual_parent_messages;
begin
  if auth.uid() is null
     or p_message is null
     or not exists(select from public.profiles p where p.id=auth.uid() and p.role='teacher')
     or not private.teaches(p_student)
     or p_language is null or p_language not in ('en','ur','ar')
     or nullif(trim(p_body),'') is null then
    raise exception 'Update unavailable';
  end if;

  -- A row lock cannot lock a UUID that has not been inserted yet. Serialize
  -- first saves and retries for this key before checking or inserting it.
  perform pg_advisory_xact_lock(hashtextextended(p_message::text,0));
  select * into existing from public.manual_parent_messages where id=p_message for update;
  if found then
    if existing.student_id is distinct from p_student
       or existing.author_id is distinct from auth.uid()
       or existing.status <> 'draft' then
      raise exception 'Update unavailable';
    end if;
    update public.manual_parent_messages
       set language=p_language, body=trim(p_body), body_simple=nullif(trim(p_simple),'')
     where id=p_message;
  else
    if exists(select from public.parent_messages where id=p_message) then
      raise exception 'Update unavailable';
    end if;
    insert into public.manual_parent_messages
      (id,student_id,session_id,author_id,language,body,body_simple,status)
    values(p_message,p_student,null,auth.uid(),p_language,trim(p_body),nullif(trim(p_simple),''),'draft');
  end if;
  return p_message;
end $$;

create function public.discard_parent_update(p_message uuid) returns void
language plpgsql security definer set search_path=''
as $$
declare msg public.manual_parent_messages;
begin
  select * into msg from public.manual_parent_messages where id=p_message for update;
  if not found or msg.session_id is not null or msg.status <> 'draft'
     or msg.author_id is distinct from auth.uid()
     or not exists(select from public.profiles p where p.id=auth.uid() and p.role='teacher')
     or not private.teaches(msg.student_id) then
    raise exception 'Update unavailable';
  end if;
  delete from public.manual_parent_messages where id=msg.id;
end $$;

-- Keep the legacy lesson-message branch's authorization and transition rules.
-- Manual drafts use stricter author-bound approval and may be approved once.
create or replace function public.send_parent_update(
  p_message uuid, p_language text, p_body text, p_simple text
) returns void
language plpgsql security definer set search_path='' as $$
declare legacy public.parent_messages; manual public.manual_parent_messages;
begin
  select * into legacy from public.parent_messages where id=p_message for update;
  if found then
    if not private.teaches(legacy.student_id) then raise exception 'Update unavailable'; end if;
    if legacy.status='sent' then return; end if;
    if p_language not in ('en','ar','ur') or nullif(trim(p_body),'') is null then
      raise exception 'Please review the update';
    end if;
    update public.parent_messages set language=p_language,body=p_body,
      body_simple=nullif(trim(p_simple),''),status='approved',approved_by=auth.uid()
      where id=legacy.id;
    update public.parent_messages set sent_at=now(),status='sent' where id=legacy.id;
    return;
  end if;

  select * into manual from public.manual_parent_messages where id=p_message for update;
  if not found or manual.author_id is distinct from auth.uid()
     or not exists(select from public.profiles p where p.id=auth.uid() and p.role='teacher')
     or not private.teaches(manual.student_id) or manual.status <> 'draft' then
    raise exception 'Update unavailable';
  end if;
  if p_language is null or p_language not in ('en','ar','ur') or nullif(trim(p_body),'') is null then
    raise exception 'Please review the update';
  end if;
  update public.manual_parent_messages
     set language=p_language,body=trim(p_body),body_simple=nullif(trim(p_simple),''),
         status='approved',approved_by=auth.uid()
   where id=manual.id;
  update public.manual_parent_messages set sent_at=now(),status='sent' where id=manual.id;
end $$;

revoke all on function public.save_manual_parent_update(uuid,uuid,text,text,text),
  public.discard_parent_update(uuid), public.send_parent_update(uuid,text,text,text)
  from public,anon;
grant execute on function public.save_manual_parent_update(uuid,uuid,text,text,text),
  public.discard_parent_update(uuid), public.send_parent_update(uuid,text,text,text)
  to authenticated;

notify pgrst, 'reload schema';
