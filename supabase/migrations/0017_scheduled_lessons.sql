-- Appointments are separate from live sessions: creating one cannot ring a child.
create table public.scheduled_lessons (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students,
  teacher_id uuid not null references public.profiles,
  org_id uuid not null references public.organisations,
  scheduled_at timestamptz not null,
  session_id uuid unique,
  created_at timestamptz not null default now(),
  foreign key (session_id, student_id) references public.sessions(id, student_id)
);
alter table public.scheduled_lessons enable row level security;
revoke all on public.scheduled_lessons from anon, authenticated;
grant select on public.scheduled_lessons to authenticated;
create policy visible_scheduled_lessons on public.scheduled_lessons for select to authenticated
  using (private.can_view(student_id));

-- Link only the matching teacher and pupil's earliest due appointment today.
-- A teacher can still call normally when there is no appointment.
create function private.link_scheduled_lesson() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.mode = 'online' then
    update public.scheduled_lessons set session_id = new.id
    where id = (
      select id from public.scheduled_lessons
      where student_id = new.student_id and teacher_id = new.teacher_id
        and org_id = new.org_id and session_id is null
        and scheduled_at::date = current_date and scheduled_at <= now()
      order by scheduled_at, id limit 1 for update skip locked
    );
  end if;
  return new;
end $$;
create trigger link_scheduled_lesson after insert on public.sessions
  for each row execute function private.link_scheduled_lesson();
revoke all on function private.link_scheduled_lesson() from public, anon, authenticated;
