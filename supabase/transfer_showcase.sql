-- Optional fictional transfer rehearsal. Apply only to the local seeded demo.
do $$
declare
  provider_org constant uuid := '00000000-0000-4000-8000-000000000071';
  teacher constant uuid := '00000000-0000-4000-8000-000000000171';
  qualification constant text := 'One-to-one Quran reading and tajweed (fictional demo qualification).';
  seed_password text;
begin
  select encrypted_password into strict seed_password
    from auth.users where id = '00000000-0000-4000-8000-000000000102'
    and email = 'amina@madrasa.test';
  insert into public.organisations (id, name, kind, country)
    values (provider_org, 'Teacher 2', 'individual', 'GB') on conflict (id) do nothing;
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    confirmation_token, recovery_token, email_change_token_new, email_change,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at
  ) values (
    '00000000-0000-0000-0000-000000000000', teacher, 'authenticated', 'authenticated',
    'teacher2@madrasa.test', seed_password, now(), '', '', '', '',
    '{"provider":"email","providers":["email"]}', '{"full_name":"Teacher 2"}', now(), now()
  ) on conflict (id) do nothing;
  insert into auth.identities
    (id, provider_id, user_id, identity_data, provider, created_at, updated_at)
  values (teacher, teacher::text, teacher,
    jsonb_build_object('sub', teacher, 'email', 'teacher2@madrasa.test', 'email_verified', true),
    'email', now(), now())
  on conflict (provider_id, provider) do nothing;
  insert into public.profiles (id, full_name, role, language, org_id)
    values (teacher, 'Teacher 2', 'teacher', 'en', provider_org) on conflict (id) do nothing;
  insert into public.marketplace_listings
    (org_id, description, lesson_details, qualifications, video_url, rate_minor, currency, published)
  values (provider_org, 'Continue your Quran reading from the passage you already know.',
    'Four individual 25-minute Quran reading lessons per month. Bring your current practice passage.',
    qualification, 'demo:reading', 3000, 'GBP', true)
  on conflict (org_id) do nothing;
  if found then
    perform public.set_individual_provider_approval(provider_org, teacher, qualification, true);
  end if;
  insert into private.provider_programmes (id, org_id, title, lesson_details, rate_minor, currency, position, active)
    values ('00000000-0000-4000-8000-000000000971', provider_org, 'Reading and tajweed',
    'Four individual 25-minute lessons each month, with practice between lessons.', 3000, 'GBP', 0, true)
    on conflict (id) do nothing;

  update public.marks set note = 'Pause and repeat this word slowly before reading the whole line.'
    where id = '00000000-0000-4000-8000-000000000505'
    and student_id = '00000000-0000-4000-8000-000000000201'
    and word_id = '86:4:6' and note is null;
  insert into public.notes (id, student_id, author_id, kind, body)
  values ('00000000-0000-4000-8000-000000000871', '00000000-0000-4000-8000-000000000201',
    '00000000-0000-4000-8000-000000000102', 'general',
    'Start at At-Tariq. Revisit the marked word in ayah 4, then listen to the full line. Ahmed reads steadily when he takes a short pause before repeating it.')
  on conflict (id) do nothing;
end $$;
