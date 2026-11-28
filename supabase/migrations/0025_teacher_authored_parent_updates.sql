-- Lesson updates remain linked to their lesson, but teachers write the text.
alter table public.parent_messages
  add column author_id uuid references public.profiles,
  add column content_origin text not null default 'teacher'
    check (content_origin in ('teacher','legacy_generated'));

update public.parent_messages m
set author_id=s.teacher_id
from public.sessions s
where s.id=m.session_id and m.author_id is null;
alter table public.parent_messages alter column author_id set not null;

-- Mark only the known end_lesson template shape as generated. Keep its stored
-- text intact; the composer hides it and lets the teacher replace it.
update public.parent_messages m
set content_origin='legacy_generated'
from public.students p
where p.id=m.student_id and m.status='draft'
  and m.body_simple is not null
  and m.body like p.full_name || '’s lesson has ended.%'
  and m.body_simple like p.full_name || '’s lesson has ended.%';

create function private.set_parent_message_author()
returns trigger language plpgsql security definer set search_path=''
as $$
declare lesson_teacher uuid; lesson_student uuid;
begin
  select teacher_id,student_id into lesson_teacher,lesson_student
    from public.sessions where id=new.session_id;
  if lesson_teacher is null or lesson_student is distinct from new.student_id then
    raise exception 'Update unavailable';
  end if;
  new.author_id:=lesson_teacher;
  return new;
end $$;
create trigger parent_message_author
before insert on public.parent_messages
for each row execute function private.set_parent_message_author();

-- Only the originating teacher sees a lesson draft. Guardians see approved
-- sent updates for a pupil they are currently linked to with consent.
drop policy visible_messages on public.parent_messages;
create policy visible_messages on public.parent_messages for select to authenticated using
  (private.administers(student_id)
   or (private.teaches(student_id) and (status='sent' or author_id=auth.uid()))
   or (private.parent_of(student_id) and status='sent'));

create or replace function public.end_lesson(
  p_session uuid,p_grades jsonb default '[]',p_next_tasks jsonb default '[]',p_note text default null
) returns uuid language plpgsql security definer set search_path='' as $$
declare lesson public.sessions; item jsonb;
begin
  select * into lesson from public.sessions where id=p_session for update;
  if not found or lesson.teacher_id<>auth.uid() or not private.teaches(lesson.student_id) then
    raise exception 'Lesson unavailable';
  end if;
  if lesson.ended_at is not null then return lesson.id; end if;
  if jsonb_typeof(p_grades) is distinct from 'array' or jsonb_typeof(p_next_tasks) is distinct from 'array' then
    raise exception 'Expected a list of tasks';
  end if;
  for item in select value from jsonb_array_elements(p_grades) loop
    if coalesce(item->>'status','') not in ('done','needs_repeat') then raise exception 'Invalid grade'; end if;
    update public.tasks set status=item->>'status',graded_in_session=lesson.id
      where id=(item->>'task_id')::uuid and student_id=lesson.student_id and status='set';
    if not found then raise exception 'Task unavailable'; end if;
  end loop;
  for item in select value from jsonb_array_elements(p_next_tasks) loop
    if string_to_array(item->>'from_word',':')::integer[]>string_to_array(item->>'to_word',':')::integer[] then
      raise exception 'Reversed word range';
    end if;
    insert into public.tasks(student_id,kind,from_word,to_word,due_date,set_by,set_in_session)
    values(lesson.student_id,item->>'kind',item->>'from_word',item->>'to_word',
      (item->>'due_date')::date,auth.uid(),lesson.id);
  end loop;
  if nullif(trim(p_note),'') is not null then
    insert into public.notes(student_id,author_id,kind,body)
    values(lesson.student_id,auth.uid(),'general',trim(p_note));
  end if;
  update public.sessions set ended_at=now(),attendance=coalesce(attendance,
    case when mode='in_person' or joined_at is not null then 'present' else 'absent' end)
  where id=lesson.id;

  -- Draft exists for the teacher to fill in. No generated wording is inserted.
  insert into public.parent_messages(student_id,session_id,language,body,body_simple,author_id)
  values(lesson.student_id,lesson.id,'en','','',auth.uid());
  return lesson.id;
end $$;

create function public.save_parent_update_draft(
  p_message uuid,p_language text,p_body text,p_simple text
) returns void language plpgsql security definer set search_path='' as $$
declare msg public.parent_messages;
begin
  select * into msg from public.parent_messages where id=p_message for update;
  if not found or msg.status<>'draft' or msg.author_id is distinct from auth.uid()
     or not exists(select from public.profiles p where p.id=auth.uid() and p.role='teacher')
     or not private.teaches(msg.student_id) then
    raise exception 'Update unavailable';
  end if;
  if p_language is null or p_language not in ('en','ur','ar') then
    raise exception 'Please choose a supported language';
  end if;
  update public.parent_messages set language=p_language,body=coalesce(p_body,''),
    body_simple=nullif(trim(p_simple),''),content_origin='teacher'
  where id=msg.id;
end $$;

-- Approval is the only send path. Require the author, current assignment, and
-- at least one consenting linked guardian; no student-facing delivery exists.
create or replace function public.send_parent_update(
  p_message uuid,p_language text,p_body text,p_simple text
) returns void language plpgsql security definer set search_path='' as $$
declare legacy public.parent_messages; manual public.manual_parent_messages;
begin
  select * into legacy from public.parent_messages where id=p_message for update;
  if found then
    if legacy.status<>'draft' or legacy.author_id is distinct from auth.uid()
       or not exists(select from public.profiles p where p.id=auth.uid() and p.role='teacher')
       or not private.teaches(legacy.student_id) then
      raise exception 'Update unavailable';
    end if;
    if not exists(select from public.guardians g where g.student_id=legacy.student_id and g.consent_at is not null) then
      raise exception 'Recipient unavailable';
    end if;
    if p_language is null or p_language not in ('en','ar','ur') or nullif(trim(p_body),'') is null then
      raise exception 'Please review the update';
    end if;
    update public.parent_messages set language=p_language,body=trim(p_body),
      body_simple=nullif(trim(p_simple),''),status='approved',approved_by=auth.uid(),content_origin='teacher'
      where id=legacy.id;
    update public.parent_messages set sent_at=now(),status='sent' where id=legacy.id;
    return;
  end if;

  select * into manual from public.manual_parent_messages where id=p_message for update;
  if not found or manual.status<>'draft' or manual.author_id is distinct from auth.uid()
     or not exists(select from public.profiles p where p.id=auth.uid() and p.role='teacher')
     or not private.teaches(manual.student_id) then
    raise exception 'Update unavailable';
  end if;
  if not exists(select from public.guardians g where g.student_id=manual.student_id and g.consent_at is not null) then
    raise exception 'Recipient unavailable';
  end if;
  if p_language is null or p_language not in ('en','ar','ur') or nullif(trim(p_body),'') is null then
    raise exception 'Please review the update';
  end if;
  update public.manual_parent_messages set language=p_language,body=trim(p_body),
    body_simple=nullif(trim(p_simple),''),status='approved',approved_by=auth.uid()
  where id=manual.id;
  update public.manual_parent_messages set sent_at=now(),status='sent' where id=manual.id;
end $$;

revoke all on function public.save_parent_update_draft(uuid,text,text,text),
  public.send_parent_update(uuid,text,text,text) from public,anon;
grant execute on function public.save_parent_update_draft(uuid,text,text,text),
  public.send_parent_update(uuid,text,text,text) to authenticated;

notify pgrst, 'reload schema';
