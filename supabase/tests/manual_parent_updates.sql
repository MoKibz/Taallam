-- Run after a local database reset with the seed data loaded.
begin;
create function pg_temp.id(n integer) returns uuid language sql immutable strict as $$
  select ('00000000-0000-4000-8000-' || lpad(n::text, 12, '0'))::uuid
$$;
create function pg_temp.check_update(ok boolean, label text) returns void language plpgsql as $$
begin if ok is distinct from true then raise exception 'Failed: %', label; end if; end $$;
create function pg_temp.denied(command text) returns boolean language plpgsql as $$
begin execute command; return false; exception when others then return true; end $$;

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select public.save_manual_parent_update(pg_temp.id(9901),pg_temp.id(201),'ur','First draft','Simple') = pg_temp.id(9901);
select public.save_manual_parent_update(pg_temp.id(9901),pg_temp.id(201),'ur','Edited draft','Edited simple') = pg_temp.id(9901);
select pg_temp.check_update((select count(*)=1 and min(body)='Edited draft' and min(body_simple)='Edited simple'
  and bool_and(author_id=pg_temp.id(102)) from public.manual_parent_messages where id=pg_temp.id(9901)),
  'retry updates the same draft without changing its authenticated author');
select pg_temp.check_update(pg_temp.denied($q$select public.save_manual_parent_update(pg_temp.id(9901),pg_temp.id(203),'en','Hijack',null)$q$),
  'cannot move a draft to another pupil');

-- Another teacher without this pupil assignment cannot see, replace, discard or send the draft.
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000103","role":"authenticated"}';
select pg_temp.check_update(not exists(select from public.manual_parent_messages where id=pg_temp.id(9901)),
  'another teacher cannot read the draft');
select pg_temp.check_update(pg_temp.denied($q$select public.save_manual_parent_update(pg_temp.id(9901),pg_temp.id(201),'en','Hijack',null)$q$),
  'another teacher cannot hijack authorship');
select pg_temp.check_update(pg_temp.denied($q$select public.discard_parent_update(pg_temp.id(9901))$q$),
  'another teacher cannot discard the draft');
select pg_temp.check_update(pg_temp.denied($q$select public.send_parent_update(pg_temp.id(9901),'en','Hijack',null)$q$),
  'another teacher cannot send the draft');

-- The parent cannot create or approve teacher-authored content.
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_update(pg_temp.denied($q$select public.save_manual_parent_update(pg_temp.id(9902),pg_temp.id(201),'en','No',null)$q$),
  'parent cannot create a manual update');
select pg_temp.check_update(pg_temp.denied($q$select public.send_parent_update(pg_temp.id(9901),'en','No',null)$q$),
  'parent cannot approve a manual update');

-- Author explicitly approves and sends; subsequent edits, sends and discards fail.
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';
select public.send_parent_update(pg_temp.id(9901),'ur','Approved update','Approved simple');
select pg_temp.check_update((select status='sent' and approved_by=pg_temp.id(102) and sent_at is not null
  from public.manual_parent_messages where id=pg_temp.id(9901)), 'teacher approval is recorded before the sent message is visible');
select pg_temp.check_update(pg_temp.denied($q$select public.send_parent_update(pg_temp.id(9901),'en','Overwrite',null)$q$),
  'sent content cannot be overwritten or re-sent');
select pg_temp.check_update(pg_temp.denied($q$select public.save_manual_parent_update(pg_temp.id(9901),pg_temp.id(201),'en','Overwrite',null)$q$),
  'sent content cannot be edited through manual save');
select pg_temp.check_update(pg_temp.denied($q$select public.discard_parent_update(pg_temp.id(9901))$q$),
  'sent content cannot be discarded');

set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000108","role":"authenticated"}';
select pg_temp.check_update(exists(select from public.manual_parent_messages where id=pg_temp.id(9901))
  and not exists(select from public.manual_parent_messages where id=pg_temp.id(9903)),
  'guardian can read the sent manual update but not a draft');
set local request.jwt.claims = '{"sub":"00000000-0000-4000-8000-000000000102","role":"authenticated"}';

select public.save_manual_parent_update(pg_temp.id(9903),pg_temp.id(201),'en','Discard me',null);
select public.discard_parent_update(pg_temp.id(9903));
select pg_temp.check_update(not exists(select from public.manual_parent_messages where id=pg_temp.id(9903)),
  'author can discard their unsent manual draft');

-- Legacy lesson messages keep their former send behavior.
select public.send_parent_update(pg_temp.id(710),'ur','Approved lesson update',null);
select pg_temp.check_update((select status='sent' and approved_by=pg_temp.id(102)
  from public.parent_messages where id=pg_temp.id(710)), 'legacy lesson draft still sends through its existing relation');
select public.send_parent_update(pg_temp.id(712),'en','Ignored repeat send',null);
select pg_temp.check_update((select body like 'Ahmed had a good lesson%' and status='sent'
  from public.parent_messages where id=pg_temp.id(712)), 'legacy already-sent message remains unchanged on retry');

-- Lesson-generated drafts remain undeletable through the manual-only operation.
select pg_temp.check_update(pg_temp.denied($q$select public.discard_parent_update(pg_temp.id(710))$q$),
  'manual discard cannot delete a lesson draft');

reset role;
rollback;
