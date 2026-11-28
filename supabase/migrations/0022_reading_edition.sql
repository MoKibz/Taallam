-- A shared page number belongs to the edition used when the lesson starts.
alter table public.sessions add column mushaf_layout text;
update public.sessions set mushaf_layout='madani15';
alter table public.sessions alter column mushaf_layout set not null;
alter table public.sessions drop constraint sessions_current_page_check,
  add constraint sessions_edition_page check (
    (mushaf_layout='madani15' and current_page between 1 and 604)
    or (mushaf_layout='indopak15' and current_page between 1 and 610)
  );

create function private.set_lesson_edition() returns trigger
language plpgsql security definer set search_path='' as $$
declare preferred text;
begin
  select s.mushaf_layout into strict preferred from public.students s
    where s.id=new.student_id for share;
  -- Older clients submit a Madani page. Preserve that meaning when the
  -- request omits the edition, including after a family's preference changes.
  if new.mushaf_layout is null then new.mushaf_layout := 'madani15';
  elsif new.mushaf_layout <> preferred then
    raise exception 'Pupil edition changed';
  end if;
  return new;
end $$;
create trigger lesson_edition before insert on public.sessions
for each row execute function private.set_lesson_edition();
revoke all on function private.set_lesson_edition() from public,anon,authenticated;
grant insert(mushaf_layout) on public.sessions to authenticated;

create function public.set_pupil_reading_edition(p_student uuid, p_layout text)
returns void language plpgsql security definer set search_path='' as $$
begin
  if p_layout is null or p_layout not in ('madani15','indopak15')
     or not (private.is_pupil(p_student) or private.parent_of(p_student)) then
    raise exception 'Edition unavailable';
  end if;
  update public.students set mushaf_layout=p_layout where id=p_student;
end $$;
revoke all on function public.set_pupil_reading_edition(uuid,text) from public,anon;
grant execute on function public.set_pupil_reading_edition(uuid,text) to authenticated;
