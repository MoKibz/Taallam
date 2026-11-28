-- Local seeded database. The correction history is shared by both UI entry points.
begin;
insert into public.sessions(id, student_id, teacher_id, org_id, mode, track, attendance, ended_at)
values ('00000000-0000-4000-8000-000000009810', '00000000-0000-4000-8000-000000000201',
        '00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000001',
        'in_person', 'reading', 'present', now());
set local role authenticated;
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000102';
do $$
declare lesson constant uuid := '00000000-0000-4000-8000-000000009810';
begin
  perform public.correct_attendance(lesson, 'present', 'late');
  perform public.correct_attendance(lesson, 'present', 'late');
  begin
    perform public.correct_attendance(lesson, 'present', 'absent');
    raise exception 'stale update succeeded';
  exception when raise_exception then
    if sqlerrm <> 'Attendance changed' then raise; end if;
  end;
  if (select count(*) from public.attendance_edits where session_id=lesson and previous='present' and replacement='late') <> 1 then
    raise exception 'unexpected correction history';
  end if;
end $$;
set local request.jwt.claim.sub='00000000-0000-4000-8000-000000000108';
do $$ begin
  perform public.correct_attendance('00000000-0000-4000-8000-000000009810', 'late', 'absent');
  raise exception 'parent correction succeeded';
exception when raise_exception then
  if sqlerrm <> 'Lesson unavailable' then raise; end if;
end $$;
rollback;
