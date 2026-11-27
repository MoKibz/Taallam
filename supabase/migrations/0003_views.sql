-- All learning aggregates inherit the caller's row-level permissions.
create view public.repeated_words with (security_invoker=true) as
select m.student_id, m.word_id, count(distinct m.session_id)::integer as session_count
from public.marks m join public.sessions s on s.id=m.session_id
where s.started_at >= now()-interval '30 days' and s.ended_at is not null
group by m.student_id, m.word_id having count(distinct m.session_id)>=2;

create view public.repeated_types with (security_invoker=true) as
with recent as (
  select id, row_number() over(partition by student_id order by started_at desc, id desc) as position
  from public.sessions where ended_at is not null
), counts as (
  select m.student_id, m.type, count(*)::integer as mark_count
  from public.marks m join recent r on r.id=m.session_id where r.position<=5
  group by m.student_id,m.type
), totals as (
  select counts.*, sum(mark_count) over(partition by student_id)::integer as total_marks from counts
)
select * from totals where total_marks>=6 and mark_count*2>total_marks;

create view public.needs_help with (security_invoker=true) as
with word_summary as (
  select student_id, count(*)::integer as word_count,
    (array_agg(word_id order by session_count desc, string_to_array(word_id, ':')::integer[]))[1] as example_word,
    max(session_count) as example_count
  from public.repeated_words group by student_id
), graded as (
  select t.student_id,t.status,row_number() over(partition by t.student_id order by s.ended_at desc,t.created_at desc,t.id desc) as position
  from public.tasks t join public.sessions s on s.id=t.graded_in_session where t.status<>'set' and s.ended_at is not null
), repeat_tasks as (
  select student_id from graded where position<=2 group by student_id
  having count(*)=2 and bool_and(status='needs_repeat')
), missed as (
  select distinct student_id from public.sessions where attendance='absent'
)
select s.*, coalesce(w.word_count,0) as repeated_word_count, w.example_word, w.example_count,
  m.student_id is not null as missed_lesson, r.student_id is not null as repeat_tasks
from public.students s left join word_summary w on w.student_id=s.id
left join missed m on m.student_id=s.id left join repeat_tasks r on r.student_id=s.id
where w.student_id is not null or m.student_id is not null or r.student_id is not null;

grant select on public.repeated_words, public.repeated_types, public.needs_help to authenticated;
revoke all on public.repeated_words, public.repeated_types, public.needs_help from anon;

create function public.correct_attendance(p_session uuid, p_previous text, p_replacement text)
returns void language plpgsql security definer set search_path='' as $$
declare lesson public.sessions;
begin
  select * into lesson from public.sessions where id=p_session for update;
  if not found or not private.teaches(lesson.student_id) then raise exception 'Lesson unavailable'; end if;
  if p_replacement is null or p_replacement not in ('late','absent','present') then raise exception 'Invalid attendance'; end if;
  if lesson.attendance=p_replacement then return; end if;
  if lesson.attendance is distinct from p_previous then raise exception 'Attendance changed'; end if;
  update public.sessions set attendance=p_replacement, attendance_edited_by=auth.uid(), attendance_edited_at=now() where id=p_session;
  insert into public.attendance_edits(session_id,student_id,edited_by,previous,replacement)
    values(p_session,lesson.student_id,auth.uid(),lesson.attendance,p_replacement);
end $$;

-- Limit names returned to people already connected to this pupil.
create function public.student_contacts(p_student uuid)
returns table(full_name text, role text, assignment_id uuid, may_change boolean)
language sql stable security definer set search_path='' as $$
  select p.full_name,p.role,a.id,
    exists(select from public.profiles caller where caller.id=auth.uid() and caller.role='admin' and caller.org_id=a.org_id)
    or (o.kind='individual' and private.parent_of(p_student))
  from public.assignments a join public.profiles p on p.id=a.teacher_id join public.organisations o on o.id=a.org_id
  where a.student_id=p_student and a.ended_at is null and private.can_view(p_student)
  union all
  select p.full_name,p.role,null::uuid,false from public.guardians g join public.profiles p on p.id=g.parent_id
  where g.student_id=p_student and g.consent_at is not null and private.can_view(p_student)
$$;

-- Admins manage their own madrasa. Guardians may change an individual teacher
-- to another madrasa teacher, or invite a known individual directly by ID.
create function public.teacher_choices(p_assignment uuid)
returns table(teacher_id uuid,full_name text,organisation text)
language sql stable security definer set search_path='' as $$
  select p.id,p.full_name,dest.name from public.assignments a
  join public.organisations src on src.id=a.org_id
  join public.profiles p on p.role='teacher'
  join public.organisations dest on dest.id=p.org_id
  where a.id=p_assignment and a.ended_at is null and dest.kind='madrasa'
    and not exists(select from public.assignments x where x.student_id=a.student_id and x.teacher_id=p.id and x.ended_at is null)
    and (exists(select from public.profiles caller where caller.id=auth.uid() and caller.role='admin' and caller.org_id=a.org_id and p.org_id=caller.org_id)
         or (src.kind='individual' and private.parent_of(a.student_id)))
  order by dest.name,p.full_name
$$;

create function public.change_teacher(p_assignment uuid, p_teacher uuid)
returns void language plpgsql security definer set search_path='' as $$
declare original public.assignments; destination uuid;
begin
  select * into original from public.assignments where id=p_assignment and ended_at is null for update;
  if not found then raise exception 'Assignment unavailable'; end if;
  select p.org_id into destination from public.profiles p join public.organisations o on o.id=p.org_id
  where p.id=p_teacher and p.role='teacher' and (
    exists(select from public.teacher_choices(original.id) choice where choice.teacher_id=p.id)
    or (o.kind='individual' and private.parent_of(original.student_id) and
        exists(select from public.organisations src where src.id=original.org_id and src.kind='individual'))
  );
  if destination is null or p_teacher=original.teacher_id then raise exception 'Teacher unavailable'; end if;
  if exists(select from public.sessions s where s.student_id=original.student_id and s.ended_at is null) then
    raise exception 'End the current lesson first';
  end if;
  update public.assignments set ended_at=now() where id=original.id;
  insert into public.assignments(student_id, teacher_id, org_id) values(original.student_id,p_teacher,destination);
end $$;

create function public.end_lesson(p_session uuid,p_grades jsonb default '[]',p_next_tasks jsonb default '[]',p_note text default null)
returns uuid language plpgsql security definer set search_path='' as $$
declare
  lesson public.sessions; item jsonb; pupil_name text; mark_count integer; common_type text;
  next_range text; next_due text; summary text; simple text;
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
    values(lesson.student_id,item->>'kind',item->>'from_word',item->>'to_word',(item->>'due_date')::date,auth.uid(),lesson.id);
  end loop;
  if nullif(trim(p_note),'') is not null then
    insert into public.notes(student_id,author_id,kind,body) values(lesson.student_id,auth.uid(),'general',trim(p_note));
  end if;
  update public.sessions set ended_at=now(), attendance=coalesce(attendance,case
      when mode='in_person' or joined_at is not null then 'present' else 'absent' end)
    where id=lesson.id;
  select full_name into pupil_name from public.students where id=lesson.student_id;
  select count(*) into mark_count from public.marks where session_id=lesson.id;
  select replace(type,'_',' ') into common_type from public.marks where session_id=lesson.id
    group by type order by count(*) desc,type limit 1;
  next_range := case when jsonb_array_length(p_next_tasks)>0 then
    (p_next_tasks->0->>'from_word') || ' – ' || (p_next_tasks->0->>'to_word') end;
  next_due := p_next_tasks->0->>'due_date';
  -- English is the checked fallback until reviewed parent-language templates ship.
  simple := pupil_name || '’s lesson has ended. ' || mark_count || case when mark_count=1 then ' mark.' else ' marks.' end;
  summary := simple || coalesce(' Lesson range: ' || lesson.from_word || ' – ' || lesson.to_word || '.', '')
    || coalesce(' Most common mistake: ' || common_type || '.', '');
  simple := simple || coalesce(' Practise ' || next_range || '.', '');
  summary := summary || coalesce(' Next task: ' || next_range || coalesce(' by ' || next_due,'') || '.', '');
  insert into public.parent_messages(student_id,session_id,language,body,body_simple)
    values(lesson.student_id,lesson.id,'en',summary,simple);
  return lesson.id;
end $$;

revoke all on function public.correct_attendance(uuid,text,text), public.student_contacts(uuid),
  public.teacher_choices(uuid),public.change_teacher(uuid,uuid),public.end_lesson(uuid,jsonb,jsonb,text) from public,anon;
grant execute on function public.correct_attendance(uuid,text,text), public.student_contacts(uuid),
  public.teacher_choices(uuid),public.change_teacher(uuid,uuid),public.end_lesson(uuid,jsonb,jsonb,text) to authenticated;
