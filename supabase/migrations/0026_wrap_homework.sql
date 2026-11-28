-- Free-form practice can stand alone or accompany the selected Quran passage.
alter table public.sessions add column homework_instruction text
  check (length(homework_instruction) between 1 and 2000);
alter table public.sessions add column homework_completed_at timestamptz;
alter table public.notes add column teacher_only boolean not null default false;
drop policy adult_pupil_history on public.notes;
create policy adult_pupil_history on public.notes for select to authenticated using (
  (private.teaches(student_id) and (not teacher_only or author_id=auth.uid()))
  or (not teacher_only and (private.administers(student_id) or private.parent_of(student_id)))
);

create function public.end_lesson_with_homework(p_session uuid, p_grades jsonb, p_next_tasks jsonb,
  p_note text, p_instruction text)
returns uuid language plpgsql security definer set search_path='' as $$
declare lesson public.sessions; instruction text := nullif(trim(p_instruction),'');
  private_note text := nullif(trim(p_note),'');
begin
  select * into lesson from public.sessions where id=p_session for update;
  if not found or lesson.teacher_id<>auth.uid() or not private.teaches(lesson.student_id) then
    raise exception 'Lesson unavailable';
  end if;
  if lesson.ended_at is not null then return lesson.id; end if;
  if length(instruction)>2000 or length(private_note)>2000 then raise exception 'Text is too long'; end if;
  perform public.end_lesson(p_session,p_grades,p_next_tasks,null);
  update public.sessions set homework_instruction=instruction where id=p_session;
  if private_note is not null then
    insert into public.notes(student_id,author_id,kind,body,teacher_only)
      values(lesson.student_id,auth.uid(),'general',private_note,true);
  end if;
  return p_session;
end $$;
revoke all on function public.end_lesson_with_homework(uuid,jsonb,jsonb,text,text) from public;
grant execute on function public.end_lesson_with_homework(uuid,jsonb,jsonb,text,text) to authenticated;


create function public.complete_lesson_homework(p_session uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
  update public.sessions set homework_completed_at=coalesce(homework_completed_at,now())
  where id=p_session and homework_instruction is not null and private.is_pupil(student_id);
  if not found then raise exception 'Homework unavailable'; end if;
end $$;
revoke all on function public.complete_lesson_homework(uuid) from public;
grant execute on function public.complete_lesson_homework(uuid) to authenticated;
