create domain public.word_id as text check (value ~ '^[1-9][0-9]*:[1-9][0-9]*:[1-9][0-9]*$');
create table organisations (
 id uuid primary key default gen_random_uuid(), name text not null,
 kind text not null check(kind in ('madrasa','individual')), country text not null,
 languages text[] not null default '{en}', tracks text[] not null default '{reading}',
 plan text not null default 'free' check(plan in ('free','paid')), minutes_per_month int not null default 180, seats int not null default 5
);
create table profiles (
 id uuid primary key references auth.users(id), full_name text not null,
 role text not null check(role in ('teacher','admin','student','parent')), language text not null default 'en',
 org_id uuid references organisations
);
create table students (
 id uuid primary key default gen_random_uuid(), profile_id uuid unique references profiles,
 full_name text not null, track text not null check(track in ('reading','hifz','both')),
 mushaf_layout text not null default 'madani15' check(mushaf_layout in ('madani15','indopak13','indopak15')), home_org_id uuid references organisations
);
create table guardians (
 student_id uuid references students, parent_id uuid references profiles, consent_at timestamptz, primary key(student_id,parent_id)
);
create table assignments (
 id uuid primary key default gen_random_uuid(), student_id uuid not null references students, teacher_id uuid not null references profiles,
 org_id uuid not null references organisations, started_at timestamptz not null default now(), ended_at timestamptz
);
create unique index active_assignment on assignments(student_id,teacher_id) where ended_at is null;
create function check_assignment() returns trigger language plpgsql set search_path = public as $$
begin
 if new.ended_at is null and (not exists(select 1 from guardians where student_id=new.student_id and consent_at is not null)
 or not exists(select 1 from profiles where id=new.teacher_id and role='teacher' and org_id=new.org_id)) then
 raise exception 'A consenting guardian and a teacher in this organisation are required'; end if;
 return new;
end $$;
create trigger assignment_consent before insert or update on assignments for each row execute function check_assignment();
create table sessions (
 id uuid primary key default gen_random_uuid(), student_id uuid not null references students, teacher_id uuid not null references profiles,
 org_id uuid not null references organisations, mode text not null check(mode in ('online','in_person')), track text not null check(track in ('reading','hifz')),
 started_at timestamptz not null default now(), ended_at timestamptz, joined_at timestamptz, current_page int not null default 1 check(current_page between 1 and 604), text_hidden boolean not null default false,
 from_word word_id, to_word word_id, attendance text check(attendance in ('absent','late','present')),
 attendance_edited_by uuid references profiles, attendance_edited_at timestamptz, recording_path text, recording_expires_at timestamptz,
 check(recording_path is null or (ended_at is not null and recording_expires_at is not null and recording_expires_at=ended_at+interval '48 hours')), unique(id,student_id)
);
create table marks (
 id uuid primary key, student_id uuid not null references students, session_id uuid not null,
 word_id word_id not null, type text not null check(type in ('tajweed','pronunciation','forgot','stop','wrong_word')), note text, created_by uuid not null references profiles,
 foreign key(session_id,student_id) references sessions(id,student_id)
);
create index marks_by_word on marks(student_id,word_id);
create index marks_by_session on marks(session_id);
create table tasks (
 id uuid primary key default gen_random_uuid(), student_id uuid not null references students, kind text not null check(kind in ('reading','sabak','sabqi','manzil')),
 from_word word_id not null, to_word word_id not null, due_date date, status text not null default 'set' check(status in ('set','done','needs_repeat')), set_by uuid not null references profiles,
 set_in_session uuid, graded_in_session uuid, self_read_at timestamptz,
 foreign key(set_in_session,student_id) references sessions(id,student_id), foreign key(graded_in_session,student_id) references sessions(id,student_id)
);
create table notes (
 id uuid primary key default gen_random_uuid(), student_id uuid not null references students, author_id uuid not null references profiles,
 kind text not null check(kind in ('strength','weakness','general')),body text not null
);
create table know_items (
 id uuid primary key default gen_random_uuid(),student_id uuid not null references students,label text not null,status text not null check(status in ('know','dont_know'))
);
create table parent_messages (
 id uuid primary key default gen_random_uuid(),student_id uuid not null references students,session_id uuid not null,language text not null,
 body text not null,body_simple text,status text not null default 'draft' check(status in ('draft','approved','sent')), approved_by uuid references profiles,sent_at timestamptz,
 foreign key(session_id,student_id) references sessions(id,student_id), unique(session_id,language),
 check(status='draft' or approved_by is not null), check(status!='sent' or sent_at is not null)
);
create table join_requests (
 id uuid primary key default gen_random_uuid(),parent_id uuid not null references profiles,org_id uuid not null references organisations,student_name text not null,
 status text not null default 'pending' check(status in ('pending','accepted','declined'))
);
create table attendance_edits (
 id uuid primary key default gen_random_uuid(),session_id uuid not null,student_id uuid not null,edited_by uuid not null references profiles, previous text, replacement text not null,
 foreign key(session_id,student_id) references sessions(id,student_id)
);
do $$ declare t text; begin
 foreach t in array array['organisations','profiles','students','guardians','assignments','sessions','marks','tasks','notes','know_items','parent_messages','join_requests','attendance_edits'] loop
 execute format('alter table %I add column created_at timestamptz not null default now()',t);
 execute format('alter table %I enable row level security',t);
 execute format('revoke all on %I from anon,authenticated',t);
 execute format('grant select on %I to authenticated',t);
 end loop;
end $$;
alter publication supabase_realtime add table sessions,parent_messages;
