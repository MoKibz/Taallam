-- The raw token is displayed once. Only a digest is kept in the database.
create table private.invites (
 digest text primary key, kind text not null check(kind in ('staff','family','device')),
 student_id uuid references students, teacher_id uuid references profiles, org_id uuid references organisations,
 recipient text, expires_at timestamptz not null, used_at timestamptz
);
create function create_provider(p_name text,p_org text,p_country text,p_individual boolean) returns void
language plpgsql security definer set search_path='' as $$
declare org uuid;
begin
 if auth.uid() is null or exists(select from public.profiles where id=auth.uid()) then raise exception 'Account already registered'; end if;
 if nullif(trim(p_name),'') is null or nullif(trim(p_org),'') is null or p_country !~ '^[A-Z]{2}$' then raise exception 'Name, organisation and country required';end if;
 insert into public.organisations(name,kind,country,tracks) values(trim(p_org),case when p_individual then 'individual' else 'madrasa' end,p_country,'{reading,hifz}') returning id into org;
 insert into public.profiles(id,full_name,role,org_id) values(auth.uid(),trim(p_name),case when p_individual then 'teacher' else 'admin' end,org);
end $$;
create function invite_staff(p_email text) returns text language plpgsql security definer set search_path='' as $$
declare org uuid; code text:=encode(extensions.gen_random_bytes(16),'hex');
begin
 select org_id into strict org from public.profiles where id=auth.uid() and role='admin';
 insert into private.invites(digest,kind,org_id,recipient,expires_at) values(encode(extensions.digest(code,'sha256'),'hex'),'staff',org,lower(trim(p_email)),now()+interval '7 days');
 return code;
end $$;
create function teaching_staff() returns table(id uuid,full_name text) language sql security definer stable set search_path='' as $$
 select t.id,t.full_name from public.profiles t join public.profiles caller on t.org_id=caller.org_id
 where caller.id=auth.uid() and t.role='teacher' and (caller.role='admin' or caller.id=t.id) order by t.full_name
$$;
create function invite_pupil(p_name text,p_track text,p_email text,p_teacher uuid) returns text language plpgsql security definer set search_path='' as $$
declare org uuid; pupil uuid; code text:=encode(extensions.gen_random_bytes(16),'hex');
begin
 if nullif(trim(p_name),'') is null or nullif(trim(p_email),'') is null then raise exception 'Name and parent email required';end if;
 select t.org_id into strict org from public.profiles t join public.teaching_staff() allowed on allowed.id=t.id where t.id=p_teacher;
 insert into public.students(full_name,track,home_org_id) values(trim(p_name),p_track,org) returning id into pupil;
 insert into private.invites(digest,kind,student_id,teacher_id,org_id,recipient,expires_at)
 values(encode(extensions.digest(code,'sha256'),'hex'),'family',pupil,p_teacher,org,lower(trim(p_email)),now()+interval '7 days');
 return code;
end $$;
create function accept_invitation(p_code text,p_name text,p_language text,p_consent boolean) returns void language plpgsql security definer set search_path='' as $$
declare invitation private.invites; email text; needed text;
begin
 select lower(u.email) into strict email from auth.users u where u.id=auth.uid() and u.email_confirmed_at is not null;
 select * into strict invitation from private.invites where digest=encode(extensions.digest(trim(p_code),'sha256'),'hex')
 and recipient=email and kind in ('staff','family') and used_at is null and expires_at>now() for update;
 needed:=case when invitation.kind='staff' then 'teacher' else 'parent' end;
 if invitation.kind='family' and p_consent is not true then raise exception 'Guardian consent required';end if;
 if nullif(trim(p_name),'') is null or p_language not in ('en','ur','ar') then raise exception 'Name and language required';end if;
 insert into public.profiles(id,role,full_name,language,org_id) values(auth.uid(),needed,trim(p_name),p_language,case when needed='teacher' then invitation.org_id end) on conflict(id) do nothing;
 if not exists(select from public.profiles where id=auth.uid() and role=needed and (needed='parent' or org_id=invitation.org_id)) then raise exception 'Account cannot accept this invitation';end if;
 if needed='parent' then
 insert into public.guardians(student_id,parent_id,consent_at) values(invitation.student_id,auth.uid(),now());
 insert into public.assignments(student_id,teacher_id,org_id) values(invitation.student_id,invitation.teacher_id,invitation.org_id);
 end if;
 update private.invites set used_at=now() where digest=invitation.digest;
end $$;
create function child_device_code(p_student uuid) returns text language plpgsql security definer set search_path='' as $$
declare code text:=upper(encode(extensions.gen_random_bytes(6),'hex'));
begin
 if not private.parent_of(p_student) then raise exception 'Pupil unavailable';end if;
 perform 1 from public.students where id=p_student for update;
 update private.invites set used_at=now() where student_id=p_student and kind='device' and used_at is null;
 insert into private.invites(digest,kind,student_id,expires_at) values(encode(extensions.digest(code,'sha256'),'hex'),'device',p_student,now()+interval '10 minutes');
 return code;
end $$;
create function redeem_device_code(p_code text) returns table(student_id uuid,profile_id uuid,full_name text) language plpgsql security definer set search_path='' as $$
declare pupil uuid;
begin
 update private.invites i set used_at=now() where kind='device' and digest=encode(extensions.digest(upper(trim(p_code)),'sha256'),'hex')
 and used_at is null and expires_at>now() returning i.student_id into strict pupil;
 return query select s.id,s.profile_id,s.full_name from public.students s where s.id=pupil;
end $$;
create function bind_child_login(p_student uuid,p_profile uuid) returns void language plpgsql security definer set search_path='' as $$
declare pupil public.students;
begin
 select * into strict pupil from public.students where id=p_student for update;
 if pupil.profile_id is not null and pupil.profile_id!=p_profile then raise exception 'Login already assigned';end if;
 insert into public.profiles(id,role,full_name) values(p_profile,'student',pupil.full_name) on conflict(id) do nothing;
 if not exists(select from public.profiles where id=p_profile and role='student') then raise exception 'Invalid login';end if;
 update public.students set profile_id=p_profile where id=pupil.id;
end $$;
do $$ declare signature text;begin
 foreach signature in array array['create_provider(text,text,text,boolean)','invite_staff(text)','teaching_staff()','invite_pupil(text,text,text,uuid)','accept_invitation(text,text,text,boolean)','child_device_code(uuid)'] loop
 execute format('revoke all on function public.%s from public,anon',signature);
 execute format('grant execute on function public.%s to authenticated',signature);
 end loop;
 foreach signature in array array['redeem_device_code(text)','bind_child_login(uuid,uuid)'] loop
 execute format('revoke all on function public.%s from public,anon,authenticated',signature);
 execute format('grant execute on function public.%s to service_role',signature);
 end loop;
end $$;
