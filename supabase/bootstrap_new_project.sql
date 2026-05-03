-- =========================================================
-- AI Study App - начальная настройка нового проекта Supabase
-- Запустите весь файл целиком в Supabase SQL Editor для нового проекта.
-- Файл создает:
-- 1. Основные таблицы
-- 2. Индексы и внешние ключи
-- 3. Триггер для профиля после регистрации
-- 4. Политики RLS
-- 5. Storage bucket и политики для загрузки syllabus-файлов
-- =========================================================

create extension if not exists pgcrypto;

-- =========================================================
-- Profiles
-- Хранит профиль приложения и отражает данные из auth.users.
-- =========================================================
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  full_name text,
  language_code text not null default 'ru',
  theme_mode text not null default 'system',
  notifications_enabled boolean not null default true,
  role text not null default 'user' check (role in ('user', 'admin', 'superadmin')),
  plan_code text not null default 'free' check (plan_code in ('free', 'pro')),
  subscription_status text not null default 'active' check (
    subscription_status in ('active', 'expired', 'cancelled')
  ),
  max_subjects integer not null default 3 check (max_subjects > 0),
  max_topics_per_subject integer not null default 4 check (max_topics_per_subject > 0),
  max_active_syllabus integer not null default 3 check (max_active_syllabus > 0),
  max_quiz_attempts_per_cycle integer not null default 5 check (max_quiz_attempts_per_cycle > 0),
  max_upload_mb integer not null default 10 check (max_upload_mb > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.profile_details (
  user_id uuid primary key references auth.users(id) on delete cascade,
  first_name text,
  last_name text,
  phone text,
  birth_date text,
  university text,
  faculty text,
  course text,
  bio text,
  avatar_preset_id text not null default 'orbit',
  custom_avatar_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_settings (
  user_id uuid primary key references auth.users(id) on delete cascade,
  language_code text not null default 'ru',
  theme_mode text not null default 'system' check (theme_mode in ('light', 'dark', 'system')),
  notifications_enabled boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.reminder_preferences (
  user_id uuid primary key references auth.users(id) on delete cascade,
  default_review_time text not null default '18:00',
  default_manual_days integer not null default 1 check (default_manual_days > 0),
  default_after_failed_days integer not null default 1 check (default_after_failed_days > 0),
  default_after_passed_days integer not null default 5 check (default_after_passed_days > 0),
  default_max_attempts integer not null default 5 check (default_max_attempts > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  fcm_token text not null,
  platform text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id, fcm_token)
);

create table if not exists public.notification_logs (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid references auth.users(id) on delete set null,
  target_user_id text not null,
  title text not null,
  body text not null,
  sent_count integer not null default 0,
  created_at timestamptz not null default now()
);

-- =========================================================
-- Subjects
-- Каждый предмет принадлежит одному авторизованному пользователю.
-- =========================================================
create table if not exists public.subjects (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  created_at timestamptz not null default now()
);

-- =========================================================
-- Syllabus files
-- Хранит метаданные загруженных файлов и результаты извлечения через AI.
-- =========================================================
create table if not exists public.syllabus_files (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  file_name text not null,
  storage_path text not null unique,
  size_bytes bigint not null check (size_bytes >= 0),
  status text not null default 'uploaded' check (
    status in ('uploaded', 'processing', 'ready', 'failed', 'deleted')
  ),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  deleted_at timestamptz,
  extracted_text text,
  topics_json jsonb not null default '[]'::jsonb,
  extraction_success boolean not null default false,
  error_message text
);

create table if not exists public.syllabus_uploads (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  file_name text not null,
  storage_path text not null unique,
  mime_type text,
  size_bytes bigint not null check (size_bytes >= 0),
  status text not null default 'uploaded' check (
    status in ('uploaded', 'processing', 'ready', 'failed', 'deleted')
  ),
  is_active boolean not null default true,
  extracted_text text,
  error_message text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- =========================================================
-- Topics
-- Тема относится к предмету и может быть создана вручную или импортирована из syllabus.
-- =========================================================
create table if not exists public.topics (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  title text not null,
  created_at timestamptz not null default now(),
  source_type text not null default 'manual' check (
    source_type in ('manual', 'syllabus')
  ),
  source_file_id uuid references public.syllabus_files(id) on delete set null,
  source_upload_id uuid references public.syllabus_uploads(id) on delete set null
);

create table if not exists public.topic_progress (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  topic_id uuid not null references public.topics(id) on delete cascade,
  status text not null default 'not_started' check (
    status in ('not_started', 'in_progress', 'completed')
  ),
  explanation_opened_at timestamptz,
  quiz_started_at timestamptz,
  completed_at timestamptz,
  last_score integer check (last_score is null or (last_score >= 0 and last_score <= 100)),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, topic_id)
);

create table if not exists public.syllabus_candidate_topics (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  syllabus_upload_id uuid not null references public.syllabus_uploads(id) on delete cascade,
  title text not null,
  note text,
  sort_order integer not null default 0 check (sort_order >= 0),
  is_selected boolean not null default false,
  is_imported boolean not null default false,
  imported_topic_id uuid references public.topics(id) on delete set null,
  created_at timestamptz not null default now(),
  selected_at timestamptz,
  imported_at timestamptz,
  check (selected_at is null or is_selected = true),
  check (imported_at is null or is_imported = true)
);

-- =========================================================
-- Reminders
-- Хранит ручные и автоматические напоминания по темам.
-- =========================================================
create table if not exists public.reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  subject_title text not null default '',
  topic_id uuid references public.topics(id) on delete set null,
  topic_title text not null,
  due_at timestamptz not null,
  source_type text not null default 'auto' check (
    source_type in ('auto', 'manual')
  ),
  status text not null default 'active' check (
    status in ('active', 'deleted')
  ),
  outcome text not null default 'not_tested' check (
    outcome in ('not_tested', 'passed', 'failed')
  ),
  max_attempts integer not null default 5 check (max_attempts > 0),
  attempts_used integer not null default 0 check (
    attempts_used >= 0 and attempts_used <= max_attempts
  ),
  last_quiz_percent integer check (
    last_quiz_percent is null or
    (last_quiz_percent >= 0 and last_quiz_percent <= 100)
  ),
  repeat_enabled boolean not null default false,
  repeat_days integer[] not null default '{}'::integer[] check (
    repeat_days <@ array[0, 1, 2, 3, 4, 5, 6]::integer[]
  ),
  last_notified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- =========================================================
-- Quiz attempts
-- Хранит завершенную попытку прохождения квиза.
-- =========================================================
create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  topic_id uuid not null references public.topics(id) on delete cascade,
  reminder_id uuid references public.reminders(id) on delete set null,
  difficulty text not null check (
    difficulty in ('easy', 'normal', 'hard', 'expert')
  ),
  total_questions integer not null check (total_questions > 0),
  correct_answers integer not null check (correct_answers >= 0),
  percent integer not null check (percent >= 0 and percent <= 100),
  attempt_number integer check (attempt_number > 0),
  created_at timestamptz not null default now()
);

-- =========================================================
-- Quiz attempt answers
-- Хранит каждый ответ внутри одной попытки квиза.
-- =========================================================
create table if not exists public.quiz_attempt_answers (
  id uuid primary key default gen_random_uuid(),
  attempt_id uuid not null references public.quiz_attempts(id) on delete cascade,
  question_order integer not null check (question_order > 0),
  question_text text not null,
  options_json jsonb not null default '[]'::jsonb,
  selected_index integer,
  correct_index integer not null check (correct_index >= 0),
  is_correct boolean not null,
  created_at timestamptz not null default now()
);

create table if not exists public.study_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  event_type text not null,
  subject_id uuid references public.subjects(id) on delete set null,
  topic_id uuid references public.topics(id) on delete set null,
  reminder_id uuid references public.reminders(id) on delete set null,
  syllabus_upload_id uuid references public.syllabus_uploads(id) on delete set null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- =========================================================
-- Indexes
-- =========================================================
create index if not exists idx_profile_details_user_id
  on public.profile_details(user_id);

create index if not exists idx_user_settings_user_id
  on public.user_settings(user_id);

create index if not exists idx_reminder_preferences_user_id
  on public.reminder_preferences(user_id);

create index if not exists idx_user_devices_user_id
  on public.user_devices(user_id);

create index if not exists idx_user_devices_fcm_token
  on public.user_devices(fcm_token);

create index if not exists idx_notification_logs_created_at
  on public.notification_logs(created_at desc);

create index if not exists idx_notification_logs_sender_id
  on public.notification_logs(sender_id);

create index if not exists idx_syllabus_files_user_id
  on public.syllabus_files(user_id);

create index if not exists idx_syllabus_files_subject_id
  on public.syllabus_files(subject_id);

create index if not exists idx_syllabus_files_user_active
  on public.syllabus_files(user_id, is_active);

create index if not exists idx_topics_source_file_id
  on public.topics(source_file_id);

create index if not exists idx_syllabus_uploads_user_id
  on public.syllabus_uploads(user_id);

create index if not exists idx_syllabus_uploads_subject_id
  on public.syllabus_uploads(subject_id);

create index if not exists idx_syllabus_uploads_user_active
  on public.syllabus_uploads(user_id, is_active);

create index if not exists idx_topics_source_upload_id
  on public.topics(source_upload_id);

create index if not exists idx_topic_progress_user_id
  on public.topic_progress(user_id);

create index if not exists idx_topic_progress_topic_id
  on public.topic_progress(topic_id);

create index if not exists idx_syllabus_candidate_topics_user_id
  on public.syllabus_candidate_topics(user_id);

create index if not exists idx_syllabus_candidate_topics_subject_id
  on public.syllabus_candidate_topics(subject_id);

create index if not exists idx_syllabus_candidate_topics_upload_id
  on public.syllabus_candidate_topics(syllabus_upload_id);

create index if not exists idx_syllabus_candidate_topics_imported_topic_id
  on public.syllabus_candidate_topics(imported_topic_id);

create unique index if not exists idx_syllabus_candidate_topics_upload_title_unique
  on public.syllabus_candidate_topics(syllabus_upload_id, lower(title));

create index if not exists reminders_user_id_idx
  on public.reminders(user_id);

create index if not exists reminders_topic_id_idx
  on public.reminders(topic_id);

create index if not exists reminders_due_at_idx
  on public.reminders(due_at);

create index if not exists reminders_due_dispatch_idx
  on public.reminders(status, due_at, last_notified_at);

create index if not exists quiz_attempts_user_id_idx
  on public.quiz_attempts(user_id);

create index if not exists quiz_attempts_topic_id_idx
  on public.quiz_attempts(topic_id);

create index if not exists quiz_attempt_answers_attempt_id_idx
  on public.quiz_attempt_answers(attempt_id);

create index if not exists idx_study_events_user_id
  on public.study_events(user_id);

create index if not exists idx_study_events_created_at
  on public.study_events(created_at);

-- =========================================================
-- Trigger: создание или обновление профиля после регистрации
-- =========================================================
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (
    id,
    email,
    full_name,
    language_code,
    role,
    plan_code,
    subscription_status
  )
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    coalesce(nullif(lower(new.raw_user_meta_data->>'language_code'), ''), 'ru'),
    'user',
    'free',
    'active'
  )
  on conflict (id) do update
  set
    email = excluded.email,
    full_name = case
      when coalesce(nullif(trim(public.profiles.full_name), ''), '') = ''
        then excluded.full_name
      else public.profiles.full_name
    end,
    language_code = case
      when coalesce(nullif(trim(public.profiles.language_code), ''), '') = ''
        then excluded.language_code
      else public.profiles.language_code
    end,
    updated_at = now();

  insert into public.profile_details (
    user_id,
    first_name,
    last_name,
    avatar_preset_id
  )
  values (
    new.id,
    split_part(coalesce(new.raw_user_meta_data->>'full_name', ''), ' ', 1),
    nullif(trim(regexp_replace(coalesce(new.raw_user_meta_data->>'full_name', ''), '^\S+\s*', '')), ''),
    'orbit'
  )
  on conflict (user_id) do nothing;

  insert into public.user_settings (
    user_id,
    language_code,
    theme_mode,
    notifications_enabled
  )
  values (
    new.id,
    coalesce(nullif(lower(new.raw_user_meta_data->>'language_code'), ''), 'ru'),
    'system',
    true
  )
  on conflict (user_id) do nothing;

  insert into public.reminder_preferences (user_id)
  values (new.id)
  on conflict (user_id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

create or replace function public.apply_profile_plan_defaults()
returns trigger
language plpgsql
as $$
begin
  if new.role = 'superadmin' then
    new.plan_code := 'pro';
    new.subscription_status := 'active';
    new.max_subjects := 100;
    new.max_topics_per_subject := 50;
    new.max_active_syllabus := 50;
    new.max_quiz_attempts_per_cycle := 20;
    new.max_upload_mb := 200;
    return new;
  end if;

  if new.role = 'admin' then
    new.plan_code := 'pro';
    new.subscription_status := 'active';
    new.max_subjects := 30;
    new.max_topics_per_subject := 20;
    new.max_active_syllabus := 20;
    new.max_quiz_attempts_per_cycle := 10;
    new.max_upload_mb := 100;
    return new;
  end if;

  if new.plan_code = 'pro' and new.subscription_status = 'active' then
    new.max_subjects := 8;
    new.max_topics_per_subject := 10;
    new.max_active_syllabus := 10;
    new.max_quiz_attempts_per_cycle := 8;
    new.max_upload_mb := 30;
  else
    new.plan_code := 'free';
    new.max_subjects := 3;
    new.max_topics_per_subject := 4;
    new.max_active_syllabus := 3;
    new.max_quiz_attempts_per_cycle := 5;
    new.max_upload_mb := 10;
  end if;

  return new;
end;
$$;

drop trigger if exists profiles_apply_plan_defaults on public.profiles;

create trigger profiles_apply_plan_defaults
before insert or update of role, plan_code, subscription_status
on public.profiles
for each row
execute function public.apply_profile_plan_defaults();

-- =========================================================
-- Row Level Security
-- =========================================================
alter table public.profiles enable row level security;
alter table public.profile_details enable row level security;
alter table public.user_settings enable row level security;
alter table public.reminder_preferences enable row level security;
alter table public.user_devices enable row level security;
alter table public.notification_logs enable row level security;
alter table public.subjects enable row level security;
alter table public.topics enable row level security;
alter table public.topic_progress enable row level security;
alter table public.syllabus_files enable row level security;
alter table public.syllabus_uploads enable row level security;
alter table public.syllabus_candidate_topics enable row level security;
alter table public.reminders enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.quiz_attempt_answers enable row level security;
alter table public.study_events enable row level security;

-- Политики для profiles
drop policy if exists profiles_select_own on public.profiles;
drop policy if exists profiles_insert_own on public.profiles;
drop policy if exists profiles_update_own on public.profiles;

create policy profiles_select_own
on public.profiles
for select
to authenticated
using (auth.uid() = id);

create policy profiles_insert_own
on public.profiles
for insert
to authenticated
with check (auth.uid() = id);

create policy profiles_update_own
on public.profiles
for update
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

-- Политики для subjects
drop policy if exists "Users manage own profile details" on public.profile_details;

create policy "Users manage own profile details"
on public.profile_details
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage own settings" on public.user_settings;

create policy "Users manage own settings"
on public.user_settings
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage own reminder preferences" on public.reminder_preferences;

create policy "Users manage own reminder preferences"
on public.reminder_preferences
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users can manage own devices" on public.user_devices;

create policy "Users can manage own devices"
on public.user_devices
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage own subjects" on public.subjects;

create policy "Users manage own subjects"
on public.subjects
for all
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage own syllabus uploads" on public.syllabus_uploads;

create policy "Users manage own syllabus uploads"
on public.syllabus_uploads
for all
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage own syllabus candidate topics" on public.syllabus_candidate_topics;

create policy "Users manage own syllabus candidate topics"
on public.syllabus_candidate_topics
for all
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

-- Политики для topics
drop policy if exists "Users manage own topics" on public.topics;

create policy "Users manage own topics"
on public.topics
for all
using (
  exists (
    select 1
    from public.subjects s
    where s.id = topics.subject_id
      and s.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.subjects s
    where s.id = topics.subject_id
      and s.user_id = auth.uid()
  )
);

-- Политики для syllabus_files
drop policy if exists "Users manage own topic progress" on public.topic_progress;

create policy "Users manage own topic progress"
on public.topic_progress
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage own syllabus files" on public.syllabus_files;

create policy "Users manage own syllabus files"
on public.syllabus_files
for all
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

-- Политики для reminders
drop policy if exists "Users can view own reminders" on public.reminders;
drop policy if exists "Users can insert own reminders" on public.reminders;
drop policy if exists "Users can update own reminders" on public.reminders;
drop policy if exists "Users can delete own reminders" on public.reminders;

create policy "Users can view own reminders"
on public.reminders
for select
using (auth.uid() = user_id);

create policy "Users can insert own reminders"
on public.reminders
for insert
with check (auth.uid() = user_id);

create policy "Users can update own reminders"
on public.reminders
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create policy "Users can delete own reminders"
on public.reminders
for delete
using (auth.uid() = user_id);

-- Политики для quiz_attempts
drop policy if exists "Users can view own quiz attempts" on public.quiz_attempts;
drop policy if exists "Users can insert own quiz attempts" on public.quiz_attempts;
drop policy if exists "Users can delete own quiz attempts" on public.quiz_attempts;

create policy "Users can view own quiz attempts"
on public.quiz_attempts
for select
using (auth.uid() = user_id);

create policy "Users can insert own quiz attempts"
on public.quiz_attempts
for insert
with check (auth.uid() = user_id);

create policy "Users can delete own quiz attempts"
on public.quiz_attempts
for delete
using (auth.uid() = user_id);

-- Политики для quiz_attempt_answers
drop policy if exists "Users can view own quiz answers" on public.quiz_attempt_answers;
drop policy if exists "Users can insert own quiz answers" on public.quiz_attempt_answers;
drop policy if exists "Users can delete own quiz answers" on public.quiz_attempt_answers;

create policy "Users can view own quiz answers"
on public.quiz_attempt_answers
for select
using (
  exists (
    select 1
    from public.quiz_attempts qa
    where qa.id = quiz_attempt_answers.attempt_id
      and qa.user_id = auth.uid()
  )
);

create policy "Users can insert own quiz answers"
on public.quiz_attempt_answers
for insert
with check (
  exists (
    select 1
    from public.quiz_attempts qa
    where qa.id = quiz_attempt_answers.attempt_id
      and qa.user_id = auth.uid()
  )
);

create policy "Users can delete own quiz answers"
on public.quiz_attempt_answers
for delete
using (
  exists (
    select 1
    from public.quiz_attempts qa
    where qa.id = quiz_attempt_answers.attempt_id
      and qa.user_id = auth.uid()
  )
);

-- =========================================================
-- Storage bucket для syllabus-файлов
-- =========================================================
drop policy if exists "Users manage own study events" on public.study_events;

create policy "Users manage own study events"
on public.study_events
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

insert into storage.buckets (id, name, public)
values ('syllabus-files', 'syllabus-files', false)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('profile-avatars', 'profile-avatars', false)
on conflict (id) do nothing;

drop policy if exists "Users can upload own syllabus files" on storage.objects;
drop policy if exists "Users can view own syllabus files" on storage.objects;
drop policy if exists "Users can delete own syllabus files" on storage.objects;
drop policy if exists "Users can update own syllabus files" on storage.objects;
drop policy if exists "Users can upload own profile avatars" on storage.objects;
drop policy if exists "Users can view own profile avatars" on storage.objects;
drop policy if exists "Users can delete own profile avatars" on storage.objects;
drop policy if exists "Users can update own profile avatars" on storage.objects;

create policy "Users can upload own syllabus files"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'syllabus-files'
  and auth.uid()::text = (storage.foldername(name))[1]
);

create policy "Users can view own syllabus files"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'syllabus-files'
  and auth.uid()::text = (storage.foldername(name))[1]
);

create policy "Users can delete own syllabus files"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'syllabus-files'
  and auth.uid()::text = (storage.foldername(name))[1]
);

create policy "Users can update own syllabus files"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'syllabus-files'
  and auth.uid()::text = (storage.foldername(name))[1]
)
with check (
  bucket_id = 'syllabus-files'
  and auth.uid()::text = (storage.foldername(name))[1]
);

create policy "Users can upload own profile avatars"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
);

create policy "Users can view own profile avatars"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
);

create policy "Users can delete own profile avatars"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
);

create policy "Users can update own profile avatars"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
)
with check (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
);
