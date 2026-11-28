-- Historical corrections and older clients represent one annotation per row.
alter table public.marks
  add column annotation_id uuid,
  add column annotation_word_index integer not null default 0 check (annotation_word_index >= 0);
grant insert(annotation_id, annotation_word_index) on public.marks to authenticated;
create unique index marks_annotation_order on public.marks(session_id, annotation_id, annotation_word_index)
  where annotation_id is not null;
notify pgrst, 'reload schema';
