alter table parent_messages add column requested_language text not null default 'en';
create function private.set_guardian_language() returns trigger language plpgsql set search_path='' as $$
begin
 new.requested_language:=coalesce((select p.language from public.guardians g join public.profiles p on p.id=g.parent_id
 where g.student_id=new.student_id and g.consent_at is not null order by g.consent_at,g.parent_id limit 1),'en');
 return new;
end $$;
create trigger draft_preference before insert on parent_messages for each row execute function private.set_guardian_language();
