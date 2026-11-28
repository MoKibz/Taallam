-- Run on the local seeded schema. All fictional users, invites and changes roll back.
begin;
create function pg_temp.check_it(ok boolean,label text) returns void language plpgsql as $$
begin
  if ok is distinct from true then raise exception 'Failed: %',label; end if;
end $$;
create function pg_temp.refuses(stmt text,reason text) returns void language plpgsql as $$
begin
  begin execute stmt;
  exception when others then
    if sqlerrm=reason then return; end if;
    raise;
  end;
  raise exception 'Expected refusal: %',reason;
end $$;
insert into auth.users(id,email) values('00000000-0000-4000-8000-000000008018','stage1@madrasa.test');
select pg_temp.check_it(not has_function_privilege('anon','public.family_signup_open(text)','execute')
  and not has_function_privilege('authenticated','private.signup_invitation(uuid)','execute')
  and not has_table_privilege('authenticated','private.family_signup_drafts','select')
  and not has_table_privilege('authenticated','private.guardian_contacts','select'),'private signup permissions');

set local role authenticated;
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000102"}';
select public.invite_pupil('Fictional prefill','hifz','stage1@madrasa.test',auth.uid()) as code \gset
select public.invite_pupil('Legacy child','reading','stage1@madrasa.test',auth.uid()) as legacy \gset
select public.invite_pupil('Transfer placeholder','reading','stage1@madrasa.test',auth.uid()) as transfer \gset
select public.invite_pupil('Expired placeholder','reading','stage1@madrasa.test',auth.uid()) as expired \gset
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000008018"}';
select pg_temp.refuses(format('select public.family_signup_open(%L)',:'code'),'Invitation unavailable');
reset role;
update auth.users set email_confirmed_at=now() where email='stage1@madrasa.test';
update private.invites set expires_at=now()-interval '1 second' where digest=encode(extensions.digest(:'expired','sha256'),'hex');
set local role authenticated;
select pg_temp.check_it(public.family_signup_open()='{"status":"none"}','no-code resume does not claim new invitations');
select pg_temp.refuses(format('select public.family_signup_open(%L)',:'expired'),'Invitation unavailable');
select public.family_signup_open(:'code') as state \gset
select (:'state'::jsonb->>'draft_id') as draft \gset
select pg_temp.check_it(:'state'::jsonb @> '{"student_name":"Fictional prefill","track":"hifz","version":1,"status":"draft"}','teacher prefill');
select pg_temp.check_it(public.family_signup_open(:'code')=:'state'::jsonb,'reopening creates no second draft');
select public.family_signup_save(:'draft',1,null,'Stage guardian','+44 7700 900123','ur');
select pg_temp.check_it(public.family_signup_open() @> '{"version":2,"student_name":null,"guardian_phone":"+44 7700 900123"}','partial data resumes without a code');
select pg_temp.refuses(format('select public.family_signup_finish(%L,2,true)',:'draft'),'Pupil name required');
select pg_temp.refuses(format('select public.family_signup_save(%L,1,null,null,null,null)',:'draft'),'Draft changed; reopen it');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000109"}';
select pg_temp.refuses(format('select public.family_signup_open(%L)',:'code'),'Invitation unavailable');
select pg_temp.refuses(format('select public.family_signup_finish(%L,2,true)',:'draft'),'Invitation unavailable');
select pg_temp.refuses(format('select public.family_signup_save(%L,2,null,null,null,null)',:'draft'),'Invitation unavailable');
select pg_temp.check_it(public.family_signup_open()='{"status":"none"}','another parent cannot resume');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000008018"}';
select public.family_signup_save(:'draft',2,'Updated pupil','Stage guardian','+44 7700 900123','ur');
select pg_temp.refuses(format('select public.family_signup_finish(%L,3,false)',:'draft'),'Guardian consent required');
reset role;
select pg_temp.check_it(not exists(select from public.profiles where id='00000000-0000-4000-8000-000000008018')
  and exists(select from private.invites where recipient='stage1@madrasa.test' and used_at is null)
  and not exists(select from public.guardians where parent_id='00000000-0000-4000-8000-000000008018'),'saving and refusal do not enroll');
-- Force a failure after enrollment writes to prove the receipt and profile roll back as well.
create function pg_temp.fail_contact() returns trigger language plpgsql as $$
begin raise exception 'Temporary contact failure'; end $$;
create trigger fail_contact before insert on private.guardian_contacts for each row execute function pg_temp.fail_contact();
set local role authenticated;
select pg_temp.refuses(format('select public.family_signup_finish(%L,3,true)',:'draft'),'Temporary contact failure');
select pg_temp.check_it(public.family_signup_open(:'code')->>'status'='draft','failed write preserves draft and token');
reset role;
drop trigger fail_contact on private.guardian_contacts;
set local role authenticated;
select pg_temp.check_it(public.family_signup_finish(:'draft',3,true)='{"status":"completed"}','finish success only');
select pg_temp.check_it(public.family_signup_finish(:'draft',2,false)='{"status":"completed"}'
  and public.family_signup_save(:'draft',1,null,null,null,null)='{"status":"completed"}'
  and public.family_signup_open(:'code')='{"status":"completed"}','idempotent replay discloses only success');
select pg_temp.check_it(public.family_signup_open()='{"status":"none"}','completed form is gone');
select pg_temp.refuses(format('select public.accept_invitation(%L,''Other'',''en'',true)',:'code'),'Invitation unavailable');
select id as pupil from public.students where full_name='Updated pupil' \gset
select id as assignment from public.assignments where student_id=:'pupil' \gset
select pg_temp.check_it((select count(*)=1 from public.guardians where student_id=:'pupil')
  and (select count(*)=1 from public.assignments where student_id=:'pupil')
  and exists(select from public.profiles where id=auth.uid() and full_name='Stage guardian' and language='ur'),'one consent, assignment and profile');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000000109"}';
select pg_temp.refuses(format('select public.family_signup_open(%L)',:'code'),'Invitation unavailable');
select pg_temp.refuses(format('select public.family_signup_finish(%L,3,true)',:'draft'),'Invitation unavailable');
set local request.jwt.claims='{"sub":"00000000-0000-4000-8000-000000008018"}';
select public.family_signup_open(:'legacy') as state \gset
select pg_temp.check_it(:'state'::jsonb->>'guardian_phone'='+44 7700 900123','private contact available only in own new form');
select (:'state'::jsonb->>'draft_id') as old_draft \gset
select public.accept_invitation(:'legacy','Stage guardian','ur',true);
select pg_temp.check_it(public.family_signup_finish(:'old_draft',1,true)='{"status":"completed"}','legacy acceptance closes pending draft');
select (public.family_signup_open(:'transfer')->>'draft_id') as moved_draft \gset
select public.accept_transfer_invite(:'transfer',:'pupil',:'assignment');
select pg_temp.refuses(format('select public.family_signup_finish(%L,1,true)',:'moved_draft'),'Invitation unavailable');
select pg_temp.refuses(format('select public.family_signup_open(%L)',:'transfer'),'Invitation unavailable');
reset role;
select pg_temp.check_it(not exists(select from private.family_signup_drafts where account_id='00000000-0000-4000-8000-000000008018'),'completed and superseded drafts removed');
rollback;
