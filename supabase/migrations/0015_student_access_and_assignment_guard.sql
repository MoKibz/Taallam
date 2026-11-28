-- Teacher notes, knowledge assessments and attendance audit entries are for
-- adults responsible for the pupil. A pupil still needs sessions for calls and
-- practice calculations, and can read their own marks and tasks.
drop policy pupil_history on public.notes;
drop policy pupil_history on public.know_items;
drop policy pupil_history on public.attendance_edits;

create policy adult_pupil_history on public.notes for select to authenticated
  using (private.teaches(student_id) or private.administers(student_id) or private.parent_of(student_id));
create policy adult_pupil_history on public.know_items for select to authenticated
  using (private.teaches(student_id) or private.administers(student_id) or private.parent_of(student_id));
create policy adult_pupil_history on public.attendance_edits for select to authenticated
  using (private.teaches(student_id) or private.administers(student_id) or private.parent_of(student_id));

-- The session insert trigger takes a share lock on this assignment. Checking
-- after acquiring the update lock closes the race between a transfer and a new
-- lesson. The guardian withdrawal RPC ends open sessions before closing it.
create function private.check_assignment_closure() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if old.ended_at is null and new.ended_at is not null and exists (
    select from public.sessions s where s.student_id = old.student_id
      and s.teacher_id = old.teacher_id and s.org_id = old.org_id
      and s.ended_at is null
  ) then
    raise exception 'End the current lesson first';
  end if;
  return new;
end $$;
create trigger assignment_closure_guard before update of ended_at on public.assignments
  for each row execute function private.check_assignment_closure();
revoke all on function private.check_assignment_closure() from public, anon, authenticated;
