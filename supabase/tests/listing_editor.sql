begin;
set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000101","role":"authenticated"}';
select public.publish_madrasa_listing('Draft details',1200,'GBP',false);
do $$ begin
  if not exists(select from public.my_madrasa_listing() where rate_minor=1200 and not published) then
    raise exception 'Admin cannot reopen unpublished listing';
  end if;
end $$;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
do $$ begin
  if exists(select from public.my_madrasa_listing()) then raise exception 'Guardian could read unpublished listing'; end if;
end $$;
rollback;
