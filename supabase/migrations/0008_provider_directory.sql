create function public.register_parent(p_name text,p_language text) returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or nullif(trim(p_name),'') is null or p_language not in ('en','ur','ar') then raise exception 'Invalid family account';end if;
 insert into public.profiles(id,role,language,full_name) values(auth.uid(),'parent',p_language,trim(p_name));
end $$;
create policy org_requests on join_requests for insert to authenticated with check(parent_id=auth.uid() and status='pending' and exists(select from profiles where id=auth.uid() and role='parent') and exists(select from organisations o where o.id=org_id and o.kind='madrasa'));
grant insert(parent_id,org_id,student_name) on join_requests to authenticated;
create function public.review_request(p_request uuid,p_teacher uuid,p_track text,p_accept boolean) returns text language plpgsql security definer set search_path='' as $$
declare req public.join_requests; email text; code text;
begin
 select r.* into strict req from public.join_requests r join public.profiles p on p.org_id=r.org_id where p.id=auth.uid() and p.role='admin' and r.id=p_request and r.status='pending' for update of r;
 if p_accept then
 if not exists(select from public.teaching_staff() where id=p_teacher) then raise exception 'Teacher unavailable';end if;
 select u.email into strict email from auth.users u where u.id=req.parent_id;
 code:=public.invite_pupil(req.student_name,p_track,email,p_teacher);
 end if;
 update public.join_requests set status=case when p_accept then 'accepted' else 'declined' end where id=req.id;
 return code;
end $$;
create function public.accept_transfer_invite(p_code text,p_student uuid,p_previous uuid) returns void language plpgsql security definer set search_path='' as $$
declare invitation private.invites; email text;
begin
 select lower(u.email) into strict email from auth.users u where u.id=auth.uid() and u.email_confirmed_at is not null;
 perform 1 from public.students where id=p_student for update;
 if not private.parent_of(p_student) then raise exception 'Pupil unavailable';end if;
 select * into strict invitation from private.invites where digest=encode(extensions.digest(trim(p_code),'sha256'),'hex') and recipient=email and kind='family' and used_at is null and expires_at>now() for update;
 if exists(select from public.sessions where student_id=p_student and ended_at is null) then raise exception 'End the live lesson before changing teacher';end if;
 if p_previous is not null then
 update public.assignments set ended_at=now() where student_id=p_student and id=p_previous and ended_at is null;
 if not found then raise exception 'Assignment unavailable';end if;
 end if;
 insert into public.assignments(student_id,teacher_id,org_id) values(p_student,invitation.teacher_id,invitation.org_id);
 update private.invites set used_at=now(),student_id=p_student where digest=invitation.digest;
 delete from public.students where id=invitation.student_id and profile_id is null and not exists(select from public.guardians where student_id=invitation.student_id);
end $$;
revoke all on function public.register_parent(text,text),public.review_request(uuid,uuid,text,boolean),public.accept_transfer_invite(text,uuid,uuid) from public,anon;
grant execute on function public.register_parent(text,text),public.review_request(uuid,uuid,text,boolean),public.accept_transfer_invite(text,uuid,uuid) to authenticated;
