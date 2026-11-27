create or replace function public.accept_invitation(p_code text,p_name text,p_language text,p_consent boolean) returns void language plpgsql security definer set search_path='' as $$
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
exception when no_data_found then
 raise exception 'Invitation unavailable';
end $$;
