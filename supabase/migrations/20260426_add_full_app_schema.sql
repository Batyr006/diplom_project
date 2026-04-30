-- Adds normalized profile/settings tables and shared app state tables.
-- Safe to run on an existing project after the older migrations.

create extension if not exists pgcrypto;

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

alter table public.syllabus_files
  add column if not exists size_bytes bigint not null default 0;

alter table public.syllabus_files
  add column if not exists deleted_at timestamptz;

alter table public.syllabus_files
  add column if not exists extracted_text text;

alter table public.syllabus_files
  add column if not exists topics_json jsonb not null default '[]'::jsonb;

alter table public.syllabus_files
  add column if not exists extraction_success boolean not null default false;

alter table public.syllabus_files
  add column if not exists error_message text;

alter table public.topics
  add column if not exists source_upload_id uuid references public.syllabus_uploads(id) on delete set null;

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

create index if not exists idx_profile_details_user_id
  on public.profile_details(user_id);

create index if not exists idx_user_settings_user_id
  on public.user_settings(user_id);

create index if not exists idx_reminder_preferences_user_id
  on public.reminder_preferences(user_id);

create index if not exists idx_topic_progress_user_id
  on public.topic_progress(user_id);

create index if not exists idx_topic_progress_topic_id
  on public.topic_progress(topic_id);

create index if not exists idx_study_events_user_id
  on public.study_events(user_id);

create index if not exists idx_study_events_created_at
  on public.study_events(created_at);

insert into public.profile_details (
  user_id,
  first_name,
  last_name,
  avatar_preset_id
)
select
  p.id,
  nullif(split_part(coalesce(p.full_name, ''), ' ', 1), ''),
  nullif(trim(substr(coalesce(p.full_name, ''), length(split_part(coalesce(p.full_name, ''), ' ', 1)) + 1)), ''),
  'orbit'
from public.profiles p
on conflict (user_id) do nothing;

insert into public.user_settings (
  user_id,
  language_code,
  theme_mode,
  notifications_enabled
)
select
  p.id,
  coalesce(nullif(p.language_code, ''), 'ru'),
  coalesce(nullif(p.theme_mode, ''), 'system'),
  coalesce(p.notifications_enabled, true)
from public.profiles p
on conflict (user_id) do nothing;

insert into public.reminder_preferences (user_id)
select p.id
from public.profiles p
on conflict (user_id) do nothing;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  profile_full_name text;
begin
  profile_full_name := coalesce(new.raw_user_meta_data->>'full_name', '');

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
    profile_full_name,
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
    nullif(split_part(profile_full_name, ' ', 1), ''),
    nullif(trim(substr(profile_full_name, length(split_part(profile_full_name, ' ', 1)) + 1)), ''),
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

alter table public.profile_details enable row level security;
alter table public.user_settings enable row level security;
alter table public.reminder_preferences enable row level security;
alter table public.topic_progress enable row level security;
alter table public.study_events enable row level security;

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

drop policy if exists "Users manage own topic progress" on public.topic_progress;

create policy "Users manage own topic progress"
on public.topic_progress
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage own study events" on public.study_events;

create policy "Users manage own study events"
on public.study_events
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

insert into storage.buckets (id, name, public)
values ('profile-avatars', 'profile-avatars', false)
on conflict (id) do nothing;

drop policy if exists "Users can upload own profile avatars" on storage.objects;
drop policy if exists "Users can view own profile avatars" on storage.objects;
drop policy if exists "Users can delete own profile avatars" on storage.objects;
drop policy if exists "Users can update own profile avatars" on storage.objects;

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
