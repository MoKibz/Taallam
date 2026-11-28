alter table public.marketplace_listings add column photo_url text check (
 length(photo_url)<=2048 and photo_url ~ '^https://[^/[:space:]@?#]+/[^[:space:]]+$');
create table private.provider_programmes (
 id uuid primary key,
 org_id uuid not null references public.organisations,
 title text not null check(length(trim(title)) between 1 and 100),
 lesson_details text not null check(length(lesson_details)<=1600),
 rate_minor integer not null check(rate_minor>=0),
 currency text not null check(currency ~ '^[A-Z]{3}$'),
 position integer not null,
 active boolean not null
);
create index active_provider_programmes on private.provider_programmes(org_id,position) where active;
revoke all on private.provider_programmes from public,anon,authenticated;

alter table public.marketplace_requests
 add column programme_id uuid references private.provider_programmes,
 add column programme_title text,
 add column rate_minor integer check(rate_minor>=0),
 add column currency text check(currency ~ '^[A-Z]{3}$');

create function private.provider_programme_options(provider uuid) returns jsonb
language sql stable set search_path='' as $$
 select coalesce(jsonb_agg(jsonb_build_object('id',p.id,'title',p.title,'lesson_details',p.lesson_details,
   'rate_minor',p.rate_minor,'currency',p.currency) order by p.position,p.id),'[]'::jsonb)
 from private.provider_programmes p where p.org_id=provider and p.active
$$;
revoke all on function private.provider_programme_options(uuid) from public,anon,authenticated;

create function public.save_provider_profile_v2(p_description text,p_rate_minor integer,p_currency text,
 p_lesson_details text,p_qualifications text,p_video_url text,p_published boolean,p_photo_url text,p_programmes jsonb)
returns void language plpgsql security definer set search_path='' as $$
declare provider uuid; provider_kind text; item jsonb; item_id uuid; submitted uuid[]:='{}'; row_position integer:=0;
begin
 -- The existing save locks this provider through the complete transaction.
 perform public.save_provider_profile(p_description,p_rate_minor,p_currency,p_lesson_details,p_qualifications,p_video_url,p_published);
 select o.id,o.kind into strict provider,provider_kind from public.organisations o where o.id=private.profile_editor_org();
 if jsonb_typeof(p_programmes) is distinct from 'array' then raise exception 'Invalid programmes'; end if;
 if jsonb_array_length(p_programmes)>10 or (provider_kind<>'madrasa' and jsonb_array_length(p_programmes)>0)
 then raise exception 'Invalid programmes'; end if;
 update public.marketplace_listings set photo_url=nullif(trim(p_photo_url),'') where org_id=provider;
 for item in select value from jsonb_array_elements(p_programmes) loop
   if jsonb_typeof(item->'title') is distinct from 'string' or jsonb_typeof(item->'rate_minor') is distinct from 'number'
      or (item->>'rate_minor') !~ '^[0-9]+$' or jsonb_typeof(item->'currency') is distinct from 'string'
      or (item ? 'lesson_details' and jsonb_typeof(item->'lesson_details') is distinct from 'string')
   then raise exception 'Invalid programme'; end if;
   item_id:=coalesce((item->>'id')::uuid,gen_random_uuid());
   if item_id=any(submitted) then raise exception 'Duplicate programme'; end if;
   insert into private.provider_programmes(id,org_id,title,lesson_details,rate_minor,currency,position,active)
   values(item_id,provider,trim(item->>'title'),trim(coalesce(item->>'lesson_details','')),
     (item->>'rate_minor')::integer,item->>'currency',row_position,true)
   on conflict(id) do update set title=excluded.title,lesson_details=excluded.lesson_details,
     rate_minor=excluded.rate_minor,currency=excluded.currency,position=excluded.position,active=true
     where provider_programmes.org_id=provider;
   if not found then raise exception 'Programme unavailable'; end if;
   submitted:=array_append(submitted,item_id);
   row_position:=row_position+1;
 end loop;
 update private.provider_programmes set active=false where org_id=provider and active and not(id=any(submitted));
end $$;

drop function public.my_provider_profile();
create function public.my_provider_profile()
returns table(org_id uuid,name text,kind text,country text,languages text[],tracks text[],
 description text,rate_minor integer,currency text,lesson_details text,qualifications text,video_url text,
 published boolean,verified boolean,view_count bigint,photo_url text,programmes jsonb)
language sql stable security definer set search_path='' as $$
 select o.id,o.name,o.kind,o.country,o.languages,o.tracks,coalesce(l.description,''),
 coalesce(l.rate_minor,0),coalesce(l.currency,'GBP'),coalesce(l.lesson_details,''),
 coalesce(l.qualifications,''),l.video_url,coalesce(l.published,false),
 private.provider_verified(o.id,l.qualifications),
 (select count(*) from private.provider_profile_views v where v.org_id=o.id), l.photo_url,
 private.provider_programme_options(o.id)
 from public.organisations o left join public.marketplace_listings l on l.org_id=o.id
 where o.id=private.profile_editor_org()
$$;

drop function public.browse_provider_profiles();
create function public.browse_provider_profiles()
returns table(org_id uuid,name text,kind text,country text,languages text[],tracks text[],
 description text,rate_minor integer,currency text,lesson_details text,qualifications text,video_url text,
 verified boolean,photo_url text,programmes jsonb)
language plpgsql stable security definer set search_path='' as $$
begin
 if not private.can_browse_providers() then raise exception 'Marketplace unavailable'; end if;
 return query select p.*,l.photo_url,private.provider_programme_options(p.org_id)
 from private.published_provider_profiles p join public.marketplace_listings l on l.org_id=p.org_id order by p.name,p.org_id;
end $$;

create function private.request_provider_place(p_student uuid,p_org uuid,p_programme uuid) returns uuid
language plpgsql set search_path='' as $$
declare existing public.marketplace_requests; request uuid; offer_title text; offer_rate integer; offer_currency text;
begin
 if not exists(select from public.profiles where id=auth.uid() and role='parent') or not private.parent_of(p_student)
 then raise exception 'Marketplace unavailable'; end if;
 perform 1 from public.students where id=p_student for update;
 perform 1 from public.organisations where id=p_org for share;
 if not private.marketplace_eligible(p_student) then raise exception 'Marketplace unavailable'; end if;
 select p.rate_minor,p.currency into offer_rate,offer_currency from private.published_provider_profiles p where p.org_id=p_org;
 if not found then raise exception 'Marketplace unavailable'; end if;
 select r.* into existing from public.marketplace_requests r where r.student_id=p_student and r.org_id=p_org and r.status='pending';
 if found then
   if existing.parent_id=auth.uid() and existing.programme_id is not distinct from p_programme then return existing.id; end if;
   raise exception 'This pupil already has a pending request';
 end if;
 if p_programme is not null then
   select p.title,p.rate_minor,p.currency into offer_title,offer_rate,offer_currency
   from private.provider_programmes p where p.id=p_programme and p.org_id=p_org and p.active;
   if not found then raise exception 'Programme unavailable'; end if;
 end if;
 insert into public.marketplace_requests(student_id,parent_id,org_id,programme_id,programme_title,rate_minor,currency)
 values(p_student,auth.uid(),p_org,p_programme,offer_title,offer_rate,offer_currency) returning id into request;
 return request;
end $$;

create or replace function public.request_marketplace_join(p_student uuid,p_org uuid) returns uuid
language sql security definer set search_path='' as $$ select private.request_provider_place(p_student,p_org,null) $$;
create function public.request_marketplace_programme(p_student uuid,p_org uuid,p_programme uuid) returns uuid
language sql security definer set search_path='' as $$ select private.request_provider_place(p_student,p_org,p_programme) $$;

drop function public.my_marketplace_requests(uuid);
create function public.my_marketplace_requests(p_student uuid)
returns table(id uuid,org_id uuid,status text,created_at timestamptz,programme_title text,rate_minor integer,currency text)
language plpgsql stable security definer set search_path='' as $$
begin
 if not private.parent_of(p_student) then raise exception 'Pupil unavailable'; end if;
 return query select r.id,r.org_id,r.status,r.created_at,r.programme_title,r.rate_minor,r.currency
 from public.marketplace_requests r where r.student_id=p_student and r.parent_id=auth.uid() order by r.created_at desc;
end $$;
drop function public.marketplace_requests_for_org();
create function public.marketplace_requests_for_org()
returns table(id uuid,student_id uuid,student_name text,status text,programme_title text,rate_minor integer,currency text)
language sql stable security definer set search_path='' as $$
 select r.id,r.student_id,s.full_name,r.status,r.programme_title,r.rate_minor,r.currency from public.marketplace_requests r
 join public.students s on s.id=r.student_id join public.profiles p on p.id=auth.uid() and p.org_id=r.org_id
 where p.role in ('admin','teacher') and r.status='pending' order by r.created_at
$$;
revoke all on function private.request_provider_place(uuid,uuid,uuid),public.my_provider_profile(),
 public.browse_provider_profiles(),public.request_marketplace_programme(uuid,uuid,uuid),public.my_marketplace_requests(uuid),
 public.marketplace_requests_for_org(),public.save_provider_profile_v2(text,integer,text,text,text,text,boolean,text,jsonb)
 from public,anon,authenticated;
grant execute on function public.my_provider_profile(),public.browse_provider_profiles(),public.request_marketplace_programme(uuid,uuid,uuid),
 public.my_marketplace_requests(uuid),public.marketplace_requests_for_org(),public.save_provider_profile_v2(text,integer,text,text,text,text,boolean,text,jsonb)
 to authenticated;
notify pgrst,'reload schema';
