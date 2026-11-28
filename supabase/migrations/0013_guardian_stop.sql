-- Serialize opening a lesson with a parent's withdrawal of the assignment.
create function private.lock_lesson_assignment() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.ended_at is null then
    perform 1 from public.assignments
      where teacher_id = new.teacher_id and student_id = new.student_id
        and org_id = new.org_id and ended_at is null for share;
    if not found then raise exception 'Teaching assignment unavailable'; end if;
  end if;
  return new;
end $$;

create trigger lock_active_assignment before insert on public.sessions
  for each row execute function private.lock_lesson_assignment();

create function public.stop_teaching_assignment(p_assignment uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  link public.assignments;
  stopped timestamptz := now();
begin
  select * into link from public.assignments
    where id = p_assignment and private.parent_of(student_id) for update;
  if not found then raise exception 'Assignment unavailable'; end if;
  if link.ended_at is not null then return; end if;

  update public.sessions
    set ended_at = stopped, attendance = coalesce(attendance,
        case when joined_at is null then 'absent' else 'present' end)
    where student_id = link.student_id and teacher_id = link.teacher_id
      and ended_at is null;

  update public.assignments set ended_at = stopped where id = link.id;
end $$;

revoke all on function private.lock_lesson_assignment() from public, anon, authenticated;
revoke all on function public.stop_teaching_assignment(uuid) from public, anon;
grant execute on function public.stop_teaching_assignment(uuid) to authenticated;
