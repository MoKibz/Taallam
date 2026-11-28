-- The enrolment directory stays pupil-scoped. Administrators can retrieve
-- their own listing, including an unpublished draft, for the editing form.
create function public.my_madrasa_listing()
returns table(description text, rate_minor integer, currency text, published boolean)
language sql stable security definer set search_path='' as $$
  select l.description,l.rate_minor,l.currency,l.published
  from public.profiles p
  join public.organisations o on o.id=p.org_id and o.kind='madrasa'
  join public.marketplace_listings l on l.org_id=o.id
  where p.id=auth.uid() and p.role='admin'
$$;
revoke all on function public.my_madrasa_listing() from public,anon;
grant execute on function public.my_madrasa_listing() to authenticated;
