create schema if not exists private;
grant usage on schema private to authenticated;
create function private.teaches(pupil uuid) returns boolean stable language sql security definer set search_path='' as $$
 select exists(select from public.assignments where student_id=pupil and teacher_id=auth.uid() and ended_at is null)
$$;
create function private.administers(pupil uuid) returns boolean stable language sql security definer set search_path='' as $$
 select exists(select from public.assignments a join public.profiles p on p.org_id=a.org_id where a.student_id=pupil and a.ended_at is null and p.id=auth.uid() and p.role='admin')
$$;
create function private.parent_of(pupil uuid) returns boolean stable language sql security definer set search_path='' as $$
 select exists(select from public.guardians where student_id=pupil and parent_id=auth.uid() and consent_at is not null)
$$;
create function private.is_pupil(pupil uuid) returns boolean stable language sql security definer set search_path='' as $$
 select exists(select from public.students where id=pupil and profile_id=auth.uid())
$$;
create function private.can_view(pupil uuid) returns boolean stable language sql set search_path='' as $$
 select private.teaches(pupil) or private.administers(pupil) or private.parent_of(pupil) or private.is_pupil(pupil)
$$;
create policy own_profile on profiles for select to authenticated using(id=auth.uid());
create policy org_directory on organisations for select to authenticated using(kind='madrasa' or id=(select org_id from profiles where id=auth.uid()) or exists(select from assignments where org_id=organisations.id));
create policy visible_students on students for select to authenticated using(private.can_view(id));
create policy visible_assignments on assignments for select to authenticated using(private.can_view(student_id));
create policy visible_guardians on guardians for select to authenticated using(parent_id=auth.uid() or private.teaches(student_id) or private.administers(student_id));
do $$ declare t text; begin
 foreach t in array array['sessions','marks','tasks','notes','know_items','attendance_edits'] loop
 execute format('create policy pupil_history on %I for select to authenticated using(private.can_view(student_id))',t);
 end loop;
end $$;
create policy visible_messages on parent_messages for select to authenticated using(private.teaches(student_id) or private.administers(student_id) or (private.parent_of(student_id) and status='sent'));
create policy own_request on join_requests for select to authenticated using(parent_id=auth.uid() or org_id=(select org_id from profiles where id=auth.uid() and role='admin'));
create function mark_task_read(task_id uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 update public.tasks t set self_read_at=now() where t.id=task_id and private.is_pupil(t.student_id);
 if not found then raise exception 'Task unavailable'; end if;
end $$;
revoke all on function mark_task_read(uuid) from public,anon;
grant execute on function mark_task_read(uuid) to authenticated;
