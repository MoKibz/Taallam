-- Individual teachers are organisations of one. Existing school listings keep their IDs.
alter table public.marketplace_listings
  add column lesson_details text not null default '' check (length(lesson_details) <= 1600),
  add column qualifications text not null default '' check (length(qualifications) <= 1200),
  add column video_url text check (length(video_url) <= 2048 and
    (video_url in ('demo:reading','demo:revision') or video_url ~ '^https://[^/[:space:]@?#]+/[^[:space:]]+$'));

-- Approval covers a specific individual and the qualifications that were checked.
create table private.provider_approvals (
  org_id uuid primary key references public.organisations,
  teacher_id uuid not null references public.profiles,
  qualifications text not null,
  approved_at timestamptz not null default now()
);
create table private.provider_profile_views (
  org_id uuid not null references public.organisations,
  viewer_id uuid not null references public.profiles on delete cascade,
  primary key (org_id,viewer_id)
);
revoke all on private.provider_approvals,private.provider_profile_views from public,anon,authenticated;

create function private.profile_editor_org() returns uuid
language sql stable set search_path='' as $$
 select o.id from public.profiles p join public.organisations o on o.id=p.org_id
 where p.id=auth.uid() and (p.role='admin' or (p.role='teacher' and o.kind='individual'))
$$;

create function private.provider_verified(p_org uuid,p_qualifications text) returns boolean
language sql stable set search_path='' as $$
 select exists(select from private.provider_approvals a
   join public.profiles t on t.id=a.teacher_id and t.org_id=a.org_id and t.role='teacher'
   where a.org_id=p_org and a.qualifications=p_qualifications)
$$;

create function public.my_provider_profile()
returns table(org_id uuid,name text,kind text,country text,languages text[],tracks text[],
 description text,rate_minor integer,currency text,lesson_details text,qualifications text,video_url text,
 published boolean,verified boolean,view_count bigint)
language sql stable security definer set search_path='' as $$
 select o.id,o.name,o.kind,o.country,o.languages,o.tracks,coalesce(l.description,''),
 coalesce(l.rate_minor,0),coalesce(l.currency,'GBP'),coalesce(l.lesson_details,''),
 coalesce(l.qualifications,''),l.video_url,coalesce(l.published,false),
 private.provider_verified(o.id,l.qualifications),
 (select count(*) from private.provider_profile_views v where v.org_id=o.id)
 from public.organisations o left join public.marketplace_listings l on l.org_id=o.id
 where o.id=private.profile_editor_org()
$$;

create function public.save_provider_profile(p_description text,p_rate_minor integer,p_currency text,
 p_lesson_details text,p_qualifications text,p_video_url text,p_published boolean)
returns void language plpgsql security definer set search_path='' as $$
declare org public.organisations; qualification text:=trim(coalesce(p_qualifications,''));
begin
 select * into org from public.organisations where id=private.profile_editor_org() for update;
 if not found or p_published is null or (p_published and nullif(trim(p_description),'') is null)
    or length(p_description)>4000 or p_rate_minor is null or p_rate_minor<0
    or p_currency is null or p_currency !~ '^[A-Z]{3}$' then raise exception 'Listing unavailable'; end if;
 if p_published and org.kind='individual' and not private.provider_verified(org.id,qualification)
    then raise exception 'Qualification approval required'; end if;
 insert into public.marketplace_listings(org_id,description,rate_minor,currency,lesson_details,qualifications,video_url,published)
 values(org.id,trim(coalesce(p_description,'')),p_rate_minor,p_currency,trim(coalesce(p_lesson_details,'')),
   qualification,nullif(trim(p_video_url),''),p_published)
 on conflict(org_id) do update set description=excluded.description,rate_minor=excluded.rate_minor,
 currency=excluded.currency,lesson_details=excluded.lesson_details,qualifications=excluded.qualifications,
 video_url=excluded.video_url,published=excluded.published,updated_at=now();
end $$;

-- Trusted staff approve the exact qualification text they reviewed; stale reviews fail.
create function public.set_individual_provider_approval(p_org uuid,p_teacher uuid,p_qualifications text,p_approved boolean)
returns void language plpgsql security definer set search_path='' as $$
begin
 perform 1 from public.organisations where id=p_org and kind='individual' for update;
 if not found or p_approved is null then raise exception 'Provider unavailable'; end if;
 if not p_approved then
   delete from private.provider_approvals where org_id=p_org;
   update public.marketplace_listings set published=false,updated_at=now() where org_id=p_org;
   return;
 end if;
 if not exists(select from public.profiles where id=p_teacher and org_id=p_org and role='teacher')
   or nullif(trim(p_qualifications),'') is null
   or not exists(select from public.marketplace_listings where org_id=p_org and qualifications=p_qualifications)
   then raise exception 'Provider unavailable'; end if;
 insert into private.provider_approvals(org_id,teacher_id,qualifications)
 values(p_org,p_teacher,p_qualifications) on conflict(org_id) do update set
 teacher_id=excluded.teacher_id,qualifications=excluded.qualifications,approved_at=now();
end $$;

revoke all on function private.profile_editor_org(),private.provider_verified(uuid,text),
 public.my_provider_profile(),public.save_provider_profile(text,integer,text,text,text,text,boolean),
 public.set_individual_provider_approval(uuid,uuid,text,boolean) from public,anon,authenticated;
grant execute on function public.my_provider_profile(),public.save_provider_profile(text,integer,text,text,text,text,boolean) to authenticated;
grant execute on function public.set_individual_provider_approval(uuid,uuid,text,boolean) to service_role;
