-- Discovery belongs to signed-in families. Consent and an available pupil are needed to join.
create function private.can_browse_providers() returns boolean
language sql stable set search_path='' as $$
 select exists(select from public.profiles where id=auth.uid() and role in ('parent','student'))
$$;

create view private.published_provider_profiles as
 select o.id as org_id,o.name,o.kind,o.country,o.languages,o.tracks,l.description,l.rate_minor,l.currency,
   l.lesson_details,l.qualifications,l.video_url,private.provider_verified(o.id,l.qualifications) as verified
 from public.organisations o join public.marketplace_listings l on o.id=l.org_id
 where l.published and (o.kind='madrasa' or private.provider_verified(o.id,l.qualifications));
revoke all on private.published_provider_profiles from public,anon,authenticated;

create function public.browse_provider_profiles()
returns table(org_id uuid,name text,kind text,country text,languages text[],tracks text[],
 description text,rate_minor integer,currency text,lesson_details text,qualifications text,video_url text,verified boolean)
language plpgsql stable security definer set search_path='' as $$
begin
 if not private.can_browse_providers() then raise exception 'Marketplace unavailable'; end if;
 return query select p.* from private.published_provider_profiles p order by p.name,p.org_id;
end $$;

create function public.provider_profile_reviews(p_org uuid)
returns table(rating integer,body text,created_at timestamptz)
language plpgsql stable security definer set search_path='' as $$
begin
 if not private.can_browse_providers() or not exists(select from private.published_provider_profiles where org_id=p_org)
 then raise exception 'Marketplace unavailable'; end if;
 return query select r.rating,r.body,r.created_at from public.marketplace_reviews r
 where r.org_id=p_org order by r.created_at desc,r.id;
end $$;

create function public.record_provider_view(p_org uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
 if not private.can_browse_providers() or not exists(select from private.published_provider_profiles where org_id=p_org)
 then raise exception 'Marketplace unavailable'; end if;
 insert into private.provider_profile_views(org_id,viewer_id) values(p_org,auth.uid()) on conflict do nothing;
end $$;

-- Older clients retain their response shape and school-only directory.
create or replace function public.browse_madrasas(p_student uuid)
returns table(org_id uuid,name text,country text,languages text[],tracks text[],description text,rate_minor integer,currency text)
language sql stable security definer set search_path='' as $$
 select p.org_id,p.name,p.country,p.languages,p.tracks,p.description,p.rate_minor,p.currency
 from public.browse_provider_profiles() p where p.kind='madrasa' order by p.name,p.org_id
$$;
create or replace function public.marketplace_reviews_for(p_student uuid,p_org uuid)
returns table(rating integer,body text,created_at timestamptz)
language sql stable security definer set search_path='' as $$
 select * from public.provider_profile_reviews(p_org)
$$;

create or replace function public.request_marketplace_join(p_student uuid,p_org uuid) returns uuid
language plpgsql security definer set search_path='' as $$
declare request uuid;
begin
 if not exists(select from public.profiles where id=auth.uid() and role='parent') or not private.parent_of(p_student)
 then raise exception 'Marketplace unavailable'; end if;
 perform 1 from public.students where id=p_student for update;
 perform 1 from public.organisations where id=p_org for share;
 if not private.marketplace_eligible(p_student) or not exists(select from private.published_provider_profiles where org_id=p_org)
 then raise exception 'Marketplace unavailable'; end if;
 select r.id into request from public.marketplace_requests r where r.student_id=p_student and r.org_id=p_org and r.status='pending' and r.parent_id=auth.uid();
 if found then return request; end if;
 if exists(select from public.marketplace_requests where student_id=p_student and org_id=p_org and status='pending')
 then raise exception 'This pupil already has a pending request'; end if;
 insert into public.marketplace_requests(student_id,parent_id,org_id) values(p_student,auth.uid(),p_org) returning id into request;
 return request;
end $$;

revoke all on function private.can_browse_providers(), public.browse_provider_profiles(),
 public.provider_profile_reviews(uuid), public.record_provider_view(uuid) from public,anon,authenticated;
grant execute on function public.browse_provider_profiles(),public.provider_profile_reviews(uuid),
 public.record_provider_view(uuid) to authenticated;

create or replace function public.review_marketplace_request(p_request uuid,p_teacher uuid,p_accept boolean) returns void
language plpgsql security definer set search_path='' as $$
declare req public.marketplace_requests;
begin
 select r.* into req from public.marketplace_requests r join public.profiles p on p.id=auth.uid()
 where r.id=p_request and r.status='pending' and p.org_id=r.org_id and p.role in ('admin','teacher');
 if not found or p_accept is null then raise exception 'Request unavailable'; end if;
 perform 1 from public.students where id=req.student_id for update;
 select * into req from public.marketplace_requests where id=p_request and status='pending' for update;
 if not found then raise exception 'Request unavailable'; end if;
 if p_accept then
   perform 1 from public.organisations where id=req.org_id for share;
   if not exists(select from private.published_provider_profiles p
      where p.org_id=req.org_id and (p.kind='madrasa' or exists(select from private.provider_approvals a
          where a.org_id=req.org_id and a.teacher_id=p_teacher)))
   then raise exception 'Provider no longer available'; end if;
   if not exists(select from public.guardians where student_id=req.student_id and parent_id=req.parent_id and consent_at is not null)
     or exists(select from public.enrolments where student_id=req.student_id and status<>'closed')
     or not exists(select from public.profiles where id=p_teacher and org_id=req.org_id and role='teacher') then
       raise exception 'Request unavailable'; end if;
   insert into public.assignments(student_id,teacher_id,org_id) values(req.student_id,p_teacher,req.org_id);
   update public.join_requests set status='declined' where id in
    (select legacy_request_id from public.marketplace_requests
     where student_id=req.student_id and id<>req.id and status='pending' and legacy_request_id is not null);
   update public.marketplace_requests set status='cancelled',reviewed_at=now(),reviewed_by=auth.uid()
    where student_id=req.student_id and id<>req.id and status='pending';
 end if;
 update public.marketplace_requests set status=case when p_accept then 'accepted' else 'declined' end,
   reviewed_at=now(),reviewed_by=auth.uid() where id=req.id;
 if req.legacy_request_id is not null then
   update public.join_requests set status=case when p_accept then 'accepted' else 'declined' end where id=req.legacy_request_id;
 end if;
end $$;
