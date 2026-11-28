begin;
set local role authenticated;
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000105"}';
select public.set_pupil_reading_edition('00000000-0000-4000-8000-000000000201','indopak15');
do $$ begin
  begin
    perform public.set_pupil_reading_edition('00000000-0000-4000-8000-000000000202','indopak15');
    raise exception 'Unexpected cross-pupil write';
  exception when raise_exception then
    if sqlerrm <> 'Edition unavailable' then raise; end if;
  end;
end $$;
reset role;
insert into public.sessions(id,student_id,teacher_id,org_id,mode,track,mushaf_layout,current_page,ended_at)
values('ef000000-0000-4000-8000-000000000022','00000000-0000-4000-8000-000000000201',
'00000000-0000-4000-8000-000000000102','00000000-0000-4000-8000-000000000001','in_person','reading','indopak15',610,now());
set local role authenticated;
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000108"}';
select public.set_pupil_reading_edition('00000000-0000-4000-8000-000000000201','madani15');
reset role;
do $$ begin
  if not exists(select from public.sessions where id='ef000000-0000-4000-8000-000000000022'
    and mushaf_layout='indopak15' and current_page=610) then
    raise exception 'Changing preference rewrote the lesson';
  end if;
  begin
    update public.sessions set current_page=611 where id='ef000000-0000-4000-8000-000000000022';
    raise exception 'Out-of-range page accepted';
  exception when check_violation then null; end;
end $$;
rollback;
