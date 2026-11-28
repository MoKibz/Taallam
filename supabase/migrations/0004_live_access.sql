-- Only the teacher currently assigned to this pupil can control this live session.
create function private.leads_lesson(lesson uuid) returns boolean stable language sql security definer set search_path='' as $$
 select exists(select from public.sessions s where s.id=lesson and s.teacher_id=auth.uid() and s.ended_at is null and private.teaches(s.student_id))
$$;
create function private.hears_lesson(lesson uuid) returns boolean stable language sql security definer set search_path='' as $$
 select exists(select from public.sessions s where s.id=lesson and s.ended_at is null and
   (private.leads_lesson(s.id) or private.is_pupil(s.student_id) or private.parent_of(s.student_id)))
$$;
create function private.topic_lesson(topic text) returns uuid immutable language sql set search_path='' as $$
 select case when topic ~ '^lesson:[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' then substring(topic from 8)::uuid end
$$;
create policy lesson_broadcast_read on realtime.messages for select to authenticated using
 (extension='broadcast' and private.hears_lesson(private.topic_lesson(realtime.topic())));
create policy lesson_broadcast_write on realtime.messages for insert to authenticated with check
 (extension='broadcast' and private.leads_lesson(private.topic_lesson(realtime.topic())));
grant insert(id,student_id,teacher_id,org_id,mode,track,from_word,to_word,current_page,attendance,started_at) on sessions to authenticated;
create policy open_lesson on sessions for insert to authenticated with check
 (teacher_id=auth.uid() and private.teaches(student_id) and org_id=(select org_id from profiles where id=auth.uid())
 and ((mode='online' and attendance is null) or (mode='in_person' and attendance='present')));
grant update(current_page,text_hidden,from_word,to_word) on sessions to authenticated;
create policy teach_lesson on sessions for update to authenticated using (private.leads_lesson(id)) with check(private.leads_lesson(id));
grant insert(id,student_id,session_id,word_id,type,note,created_by),delete on marks to authenticated;
create policy add_mark on marks for insert to authenticated with check (private.leads_lesson(session_id) and created_by=auth.uid());
create policy remove_mark on marks for delete to authenticated using (private.leads_lesson(session_id));
grant insert(student_id,author_id,kind,body) on notes to authenticated;
create policy write_note on notes for insert to authenticated with check (private.teaches(student_id) and author_id=auth.uid());
grant insert(student_id,label,status),update(status),delete on know_items to authenticated;
create policy manage_knowledge on know_items for all to authenticated using(private.teaches(student_id)) with check(private.teaches(student_id));
create function join_lesson(p_session uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 update public.sessions s set joined_at=coalesce(joined_at,now()),attendance=coalesce(attendance,'present')
 where s.id=p_session and s.mode='online' and s.ended_at is null and private.is_pupil(s.student_id)
 and exists(select from public.assignments a where a.student_id=s.student_id and a.teacher_id=s.teacher_id and a.ended_at is null);
 if not found then raise exception 'Lesson unavailable'; end if;
end $$;
revoke all on function join_lesson(uuid) from public,anon;
grant execute on function join_lesson(uuid) to authenticated;
