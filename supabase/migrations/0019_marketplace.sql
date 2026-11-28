-- Enrolment remains open during a leave request or a safety stop, even when
-- no teacher currently has access. Progress remains owned by the pupil.
create table public.enrolments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students,
  org_id uuid not null references public.organisations,
  status text not null default 'active' check (status in ('active','leave_requested','closed')),
  requested_by uuid references public.profiles,
  requested_at timestamptz,
  safety_stopped_at timestamptz,
  closed_at timestamptz,
  closed_by uuid references public.profiles,
  closed_via text check (closed_via in ('teacher','support')),
  created_at timestamptz not null default now(),
  check ((status = 'closed') = (closed_at is not null))
);
create unique index one_open_enrolment_per_pupil on public.enrolments(student_id) where status <> 'closed';
-- Earlier versions did not record confirmed departures. At cutover only a
-- current assignment establishes an open enrolment; ended-only history stays closed.
insert into public.enrolments(student_id,org_id)
  select distinct on (student_id) student_id,org_id from public.assignments
  where ended_at is null order by student_id,started_at desc,id desc;
-- Do not silently decide which organisation owns an already ambiguous record.
do $$ begin
 if exists(select student_id from public.assignments where ended_at is null
           group by student_id having count(distinct org_id)>1) then
   raise exception 'Resolve pupils assigned across multiple organisations before applying marketplace';
 end if;
end $$;
alter table public.assignments add column enrolment_id uuid references public.enrolments;
update public.assignments a set enrolment_id=e.id from public.enrolments e
 where a.student_id=e.student_id and a.org_id=e.org_id and e.status='active' and a.ended_at is null;
alter table public.enrolments enable row level security;
revoke all on public.enrolments from public,anon,authenticated;
grant select on public.enrolments to authenticated;
create policy enrolment_view on public.enrolments for select to authenticated
  using (private.parent_of(student_id) or private.teaches(student_id) or private.administers(student_id));

create function private.check_enrolment_assignment() returns trigger
language plpgsql security definer set search_path='' as $$
declare link public.enrolments;
begin
 if new.ended_at is not null then return new; end if;
 perform 1 from public.students where id=new.student_id for update;
 select * into link from public.enrolments where student_id=new.student_id and status<>'closed' for update;
 if found then
   if link.org_id<>new.org_id or link.status<>'active' or link.safety_stopped_at is not null then
     raise exception 'Enrolment unavailable';
   end if;
 else
   insert into public.enrolments(student_id,org_id) values(new.student_id,new.org_id) returning * into link;
 end if;
 new.enrolment_id := link.id;
 return new;
end $$;
create trigger enrolment_assignment_guard before insert or update of student_id,org_id,ended_at on public.assignments
  for each row execute function private.check_enrolment_assignment();
revoke all on function private.check_enrolment_assignment() from public,anon,authenticated;

create table public.marketplace_listings (
  org_id uuid primary key references public.organisations,
  description text not null,
  rate_minor integer not null check(rate_minor>=0),
  currency text not null check(currency ~ '^[A-Z]{3}$'),
  published boolean not null default false,
  updated_at timestamptz not null default now()
);
create table public.marketplace_reviews (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organisations,
  student_id uuid not null references public.students,
  parent_id uuid not null references public.profiles,
  rating integer not null check(rating between 1 and 5),
  body text not null check(length(trim(body)) between 1 and 2000),
  created_at timestamptz not null default now(),
  unique(org_id,student_id,parent_id)
);
create table public.marketplace_requests (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students,
  parent_id uuid not null references public.profiles,
  org_id uuid not null references public.organisations,
  legacy_request_id uuid unique references public.join_requests,
  status text not null default 'pending' check(status in ('pending','accepted','declined','cancelled')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references public.profiles
);
create unique index one_pending_marketplace_request on public.marketplace_requests(student_id,org_id) where status='pending';
-- Carry forward an old request only when it matches exactly one consenting,
-- currently unenrolled pupil. Ambiguous name-only requests remain read-only.
insert into public.marketplace_requests(student_id,parent_id,org_id,legacy_request_id)
select (array_agg(s.id))[1],r.parent_id,r.org_id,r.id
from public.join_requests r join public.guardians g on g.parent_id=r.parent_id and g.consent_at is not null
join public.students s on s.id=g.student_id and lower(trim(s.full_name))=lower(trim(r.student_name))
where r.status='pending' and not exists(select from public.enrolments e where e.student_id=s.id and e.status<>'closed')
group by r.id having count(*)=1 on conflict do nothing;
do $$ declare t text; begin
 foreach t in array array['marketplace_listings','marketplace_reviews','marketplace_requests'] loop
   execute format('alter table public.%I enable row level security',t);
   execute format('revoke all on public.%I from public,anon,authenticated',t);
 end loop;
end $$;
-- Legacy organisation and name-only request routes must not bypass pupil eligibility.
drop policy org_directory on public.organisations;
create policy connected_organisations on public.organisations for select to authenticated using
 (id=(select org_id from public.profiles where id=auth.uid())
  or exists(select from public.assignments where org_id=organisations.id));
drop policy org_requests on public.join_requests;
revoke insert on public.join_requests from authenticated;
revoke execute on function public.review_request(uuid,uuid,text,boolean) from authenticated;

create or replace function public.teacher_choices(p_assignment uuid)
returns table(teacher_id uuid,full_name text,organisation text)
language sql stable security definer set search_path='' as $$
  select p.id,p.full_name,o.name from public.assignments a
  join public.profiles p on p.org_id=a.org_id and p.role='teacher'
  join public.organisations o on o.id=p.org_id
  where a.id=p_assignment and a.ended_at is null
    and (exists(select from public.profiles caller where caller.id=auth.uid() and caller.role='admin' and caller.org_id=a.org_id)
      or private.parent_of(a.student_id))
    and not exists(select from public.assignments x where x.student_id=a.student_id and x.teacher_id=p.id and x.ended_at is null)
  order by p.full_name
$$;

create function public.publish_madrasa_listing(p_description text,p_rate_minor integer,p_currency text,p_published boolean)
returns void language plpgsql security definer set search_path='' as $$
declare org uuid;
begin
 select p.org_id into org from public.profiles p join public.organisations o on o.id=p.org_id
 where p.id=auth.uid() and p.role='admin' and o.kind='madrasa';
 if org is null or nullif(trim(p_description),'') is null or length(p_description)>4000
    or p_rate_minor is null or p_rate_minor<0 or p_currency is null or p_currency !~ '^[A-Z]{3}$' or p_published is null then
   raise exception 'Listing unavailable';
 end if;
 insert into public.marketplace_listings(org_id,description,rate_minor,currency,published)
 values(org,trim(p_description),p_rate_minor,p_currency,p_published)
 on conflict(org_id) do update set description=excluded.description,rate_minor=excluded.rate_minor,
   currency=excluded.currency,published=excluded.published,updated_at=now();
end $$;
create function private.marketplace_eligible(p_student uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select private.parent_of(p_student) and not exists(select from public.enrolments where student_id=p_student and status<>'closed')
   and not exists(select from public.assignments where student_id=p_student and ended_at is null)
$$;
create function public.browse_madrasas(p_student uuid)
returns table(org_id uuid,name text,country text,languages text[],tracks text[],description text,rate_minor integer,currency text)
language plpgsql stable security definer set search_path='' as $$
begin
 if not private.marketplace_eligible(p_student) then raise exception 'Marketplace unavailable'; end if;
 return query select o.id,o.name,o.country,o.languages,o.tracks,l.description,l.rate_minor,l.currency
 from public.marketplace_listings l join public.organisations o on o.id=l.org_id
 where l.published and o.kind='madrasa' order by o.name,o.id;
end $$;
create function public.marketplace_reviews_for(p_student uuid,p_org uuid)
returns table(rating integer,body text,created_at timestamptz)
language plpgsql stable security definer set search_path='' as $$
begin
 if not private.marketplace_eligible(p_student) or not exists(select from public.marketplace_listings where org_id=p_org and published) then
   raise exception 'Marketplace unavailable'; end if;
 return query select r.rating,r.body,r.created_at from public.marketplace_reviews r where r.org_id=p_org order by r.created_at desc;
end $$;
create function public.write_marketplace_review(p_student uuid,p_org uuid,p_rating integer,p_body text)
returns void language plpgsql security definer set search_path='' as $$
begin
 if not private.parent_of(p_student) or not exists(select from auth.users u where u.id=auth.uid() and u.email_confirmed_at is not null)
   or not exists(select from public.sessions s where s.student_id=p_student and s.org_id=p_org
   and s.ended_at is not null and s.attendance in ('present','late')) then raise exception 'Review unavailable'; end if;
 insert into public.marketplace_reviews(student_id,parent_id,org_id,rating,body)
 values(p_student,auth.uid(),p_org,p_rating,trim(p_body))
 on conflict(org_id,student_id,parent_id) do update set rating=excluded.rating,body=excluded.body,created_at=now();
end $$;
create function public.request_marketplace_join(p_student uuid,p_org uuid) returns uuid
language plpgsql security definer set search_path='' as $$
declare request uuid;
begin
 perform 1 from public.students where id=p_student for update;
 if not private.marketplace_eligible(p_student) or not exists(select from public.marketplace_listings l
   join public.organisations o on o.id=l.org_id where l.org_id=p_org and l.published and o.kind='madrasa') then
   raise exception 'Marketplace unavailable'; end if;
 insert into public.marketplace_requests(student_id,parent_id,org_id) values(p_student,auth.uid(),p_org) returning id into request;
 return request;
end $$;
create function public.marketplace_requests_for_org() returns table(id uuid,student_id uuid,student_name text,status text)
language sql stable security definer set search_path='' as $$
 select r.id,r.student_id,s.full_name,r.status from public.marketplace_requests r
 join public.students s on s.id=r.student_id join public.profiles p on p.id=auth.uid() and p.org_id=r.org_id
 where p.role in ('admin','teacher') and r.status='pending' order by r.created_at
$$;
create function public.review_marketplace_request(p_request uuid,p_teacher uuid,p_accept boolean) returns void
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

create function public.request_enrolment_leave(p_student uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
 perform 1 from public.students where id=p_student for update;
 if not private.parent_of(p_student) then raise exception 'Enrolment unavailable'; end if;
 update public.enrolments set status='leave_requested',requested_by=auth.uid(),requested_at=now()
  where student_id=p_student and status='active';
 if not found and not exists(select from public.enrolments where student_id=p_student and status='leave_requested') then
   raise exception 'Enrolment unavailable'; end if;
end $$;

create function public.stop_student_lessons(p_student uuid) returns void
language plpgsql security definer set search_path='' as $$
begin
 perform 1 from public.students where id=p_student for update;
 if not private.parent_of(p_student) then raise exception 'Enrolment unavailable'; end if;
 perform 1 from public.enrolments where student_id=p_student and status<>'closed' for update;
 if not found then raise exception 'Enrolment unavailable'; end if;
 perform 1 from public.assignments where student_id=p_student and ended_at is null order by id for update;
 update public.sessions set ended_at=now(),attendance=coalesce(attendance,case when joined_at is null and mode='online' then 'absent' else 'present' end)
   where student_id=p_student and ended_at is null;
 update public.assignments set ended_at=now() where student_id=p_student and ended_at is null;
 update public.enrolments set safety_stopped_at=coalesce(safety_stopped_at,now()) where student_id=p_student and status<>'closed';
end $$;

create function private.close_enrolment(p_enrolment uuid,p_support boolean) returns void
language plpgsql security definer set search_path='' as $$
declare link public.enrolments;
begin
 select * into link from public.enrolments where id=p_enrolment;
 if not found then raise exception 'Enrolment unavailable'; end if;
 perform 1 from public.students where id=link.student_id for update;
 select * into link from public.enrolments where id=p_enrolment for update;
 if not p_support and not exists(
   select from public.assignments a join public.profiles p on p.id=a.teacher_id
    where a.enrolment_id=link.id and a.teacher_id=auth.uid() and p.role='teacher'
      and (a.ended_at is null or (not exists(select from public.assignments active where active.enrolment_id=link.id and active.ended_at is null)
        and a.ended_at=(select max(last.ended_at) from public.assignments last where last.enrolment_id=link.id)))
 ) then raise exception 'Enrolment unavailable'; end if;
 if link.status='closed' then return; end if;
 if link.status<>'leave_requested' then raise exception 'Enrolment unavailable'; end if;
 perform 1 from public.assignments where student_id=link.student_id and ended_at is null order by id for update;
 update public.sessions set ended_at=now(),attendance=coalesce(attendance,case when joined_at is null and mode='online' then 'absent' else 'present' end)
  where student_id=link.student_id and ended_at is null;
 update public.assignments set ended_at=now() where student_id=link.student_id and ended_at is null;
 update public.enrolments set status='closed',closed_at=now(),closed_by=case when p_support then null else auth.uid() end,
  closed_via=case when p_support then 'support' else 'teacher' end where id=link.id;
end $$;
create function public.confirm_enrolment_leave(p_enrolment uuid) returns void
language sql security definer set search_path='' as $$ select private.close_enrolment(p_enrolment,false) $$;
create function public.support_confirm_enrolment_leave(p_enrolment uuid) returns void
language sql security definer set search_path='' as $$ select private.close_enrolment(p_enrolment,true) $$;

revoke all on function private.marketplace_eligible(uuid),private.close_enrolment(uuid,boolean) from public,anon,authenticated;
revoke all on function public.publish_madrasa_listing(text,integer,text,boolean),public.browse_madrasas(uuid),
 public.marketplace_reviews_for(uuid,uuid),public.write_marketplace_review(uuid,uuid,integer,text),
 public.request_marketplace_join(uuid,uuid),public.marketplace_requests_for_org(),
 public.review_marketplace_request(uuid,uuid,boolean),public.request_enrolment_leave(uuid),
 public.stop_student_lessons(uuid),public.confirm_enrolment_leave(uuid),public.support_confirm_enrolment_leave(uuid)
 from public,anon,authenticated;
grant execute on function public.publish_madrasa_listing(text,integer,text,boolean),public.browse_madrasas(uuid),
 public.marketplace_reviews_for(uuid,uuid),public.write_marketplace_review(uuid,uuid,integer,text),
 public.request_marketplace_join(uuid,uuid),public.marketplace_requests_for_org(),
 public.review_marketplace_request(uuid,uuid,boolean),public.request_enrolment_leave(uuid),
 public.stop_student_lessons(uuid),public.confirm_enrolment_leave(uuid) to authenticated;
grant execute on function public.support_confirm_enrolment_leave(uuid) to service_role;

-- New families create an owned pupil before browsing. Explicit consent is
-- recorded now; no teaching assignment or public listing is created.
create function public.create_family_pupil(p_name text,p_track text,p_consent boolean) returns uuid
language plpgsql security definer set search_path='' as $$
declare pupil uuid;
begin
 if not exists(select from public.profiles where id=auth.uid() and role='parent')
   or nullif(trim(p_name),'') is null or p_track not in ('reading','hifz','both') or p_consent is not true then
   raise exception 'Pupil unavailable'; end if;
 insert into public.students(full_name,track) values(trim(p_name),p_track) returning id into pupil;
 insert into public.guardians(student_id,parent_id,consent_at) values(pupil,auth.uid(),now());
 return pupil;
end $$;
revoke all on function public.create_family_pupil(text,text,boolean) from public,anon;
grant execute on function public.create_family_pupil(text,text,boolean) to authenticated;

-- After a safety stop, the responsible teacher sees only the request ID and
-- date, never the pupil name or record, until the departure is confirmed.
create function public.pending_enrolment_leaves()
returns table(enrolment_id uuid,requested_at timestamptz)
language sql stable security definer set search_path='' as $$
 select e.id,e.requested_at from public.enrolments e
 where e.status='leave_requested' and exists(select from public.assignments a
   join public.profiles p on p.id=a.teacher_id and p.role='teacher'
   where a.enrolment_id=e.id and a.teacher_id=auth.uid()
     and (a.ended_at is null or (not exists(select from public.assignments active where active.enrolment_id=e.id and active.ended_at is null)
       and a.ended_at=(select max(last.ended_at) from public.assignments last where last.enrolment_id=e.id)))) order by e.requested_at,e.id
$$;
revoke all on function public.pending_enrolment_leaves() from public,anon;
grant execute on function public.pending_enrolment_leaves() to authenticated;

create function public.my_marketplace_requests(p_student uuid)
returns table(id uuid,org_id uuid,status text,created_at timestamptz)
language plpgsql stable security definer set search_path='' as $$
begin
 if not private.parent_of(p_student) then raise exception 'Pupil unavailable'; end if;
 return query select r.id,r.org_id,r.status,r.created_at from public.marketplace_requests r
   where r.student_id=p_student and r.parent_id=auth.uid() order by r.created_at desc;
end $$;
revoke all on function public.my_marketplace_requests(uuid) from public,anon;
grant execute on function public.my_marketplace_requests(uuid) to authenticated;
