alter table public.students add column picture text not null default 'car'
  check (picture in ('car', 'rocket', 'kite', 'boat', 'ball', 'plane', 'bike'));

create function public.choose_pupil_picture(p_student uuid, p_picture text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  update public.students set picture = p_picture
    where id = p_student and profile_id = (select auth.uid());
  if not found then
    raise exception 'Student account required' using errcode = '42501';
  end if;
end;
$$;
revoke all on function public.choose_pupil_picture(uuid, text) from public, anon;
grant execute on function public.choose_pupil_picture(uuid, text) to authenticated;
