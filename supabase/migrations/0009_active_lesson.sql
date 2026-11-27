create unique index one_open_lesson_per_mode on sessions(teacher_id, student_id, mode) where ended_at is null;
