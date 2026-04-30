-- Profile language, roles, subscription limits, and DB guardrails.

alter table public.profiles
  add column if not exists role text not null default 'user'
    check (role in ('user', 'admin', 'superadmin'));

alter table public.profiles
  add column if not exists plan_code text not null default 'free'
    check (plan_code in ('free', 'pro'));

alter table public.profiles
  add column if not exists subscription_status text not null default 'active'
    check (subscription_status in ('active', 'expired', 'cancelled'));

alter table public.profiles
  add column if not exists max_subjects integer not null default 3
    check (max_subjects > 0);

alter table public.profiles
  add column if not exists max_topics_per_subject integer not null default 4
    check (max_topics_per_subject > 0);

alter table public.profiles
  add column if not exists max_active_syllabus integer not null default 3
    check (max_active_syllabus > 0);

alter table public.profiles
  add column if not exists max_quiz_attempts_per_cycle integer not null default 5
    check (max_quiz_attempts_per_cycle > 0);

alter table public.profiles
  add column if not exists max_upload_mb integer not null default 10
    check (max_upload_mb > 0);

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

  return new;
end;
$$;

insert into public.profiles (
  id,
  email,
  full_name,
  language_code,
  role,
  plan_code,
  subscription_status
)
select
  u.id,
  u.email,
  coalesce(u.raw_user_meta_data->>'full_name', ''),
  coalesce(nullif(lower(u.raw_user_meta_data->>'language_code'), ''), 'ru'),
  'user',
  'free',
  'active'
from auth.users as u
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

create or replace function public.enforce_subject_limit()
returns trigger
language plpgsql
as $$
declare
  allowed_count integer;
  current_count integer;
begin
  select p.max_subjects
    into allowed_count
  from public.profiles p
  where p.id = new.user_id;

  allowed_count := coalesce(allowed_count, 3);

  select count(*)
    into current_count
  from public.subjects s
  where s.user_id = new.user_id;

  if current_count >= allowed_count then
    raise exception 'Subject limit reached for current plan';
  end if;

  return new;
end;
$$;

drop trigger if exists subjects_enforce_limit on public.subjects;

create trigger subjects_enforce_limit
before insert on public.subjects
for each row
execute function public.enforce_subject_limit();

create or replace function public.enforce_topic_limit()
returns trigger
language plpgsql
as $$
declare
  owner_id uuid;
  allowed_count integer;
  current_count integer;
begin
  select s.user_id
    into owner_id
  from public.subjects s
  where s.id = new.subject_id;

  if owner_id is null then
    raise exception 'Subject not found for topic';
  end if;

  select p.max_topics_per_subject
    into allowed_count
  from public.profiles p
  where p.id = owner_id;

  allowed_count := coalesce(allowed_count, 4);

  select count(*)
    into current_count
  from public.topics t
  where t.subject_id = new.subject_id;

  if current_count >= allowed_count then
    raise exception 'Topic limit reached for current plan';
  end if;

  return new;
end;
$$;

drop trigger if exists topics_enforce_limit on public.topics;

create trigger topics_enforce_limit
before insert on public.topics
for each row
execute function public.enforce_topic_limit();

create or replace function public.enforce_syllabus_limits()
returns trigger
language plpgsql
as $$
declare
  allowed_active integer;
  allowed_upload_mb integer;
  current_active integer;
begin
  select
    p.max_active_syllabus,
    p.max_upload_mb
  into
    allowed_active,
    allowed_upload_mb
  from public.profiles p
  where p.id = new.user_id;

  allowed_active := coalesce(allowed_active, 3);
  allowed_upload_mb := coalesce(allowed_upload_mb, 10);

  if new.size_bytes > (allowed_upload_mb::bigint * 1024 * 1024) then
    raise exception 'Upload size limit reached for current plan';
  end if;

  select count(*)
    into current_active
  from public.syllabus_files sf
  where sf.user_id = new.user_id
    and sf.is_active = true
    and coalesce(sf.status, '') <> 'deleted'
    and sf.deleted_at is null;

  if current_active >= allowed_active then
    raise exception 'Active syllabus limit reached for current plan';
  end if;

  return new;
end;
$$;

drop trigger if exists syllabus_files_enforce_limit on public.syllabus_files;

create trigger syllabus_files_enforce_limit
before insert on public.syllabus_files
for each row
execute function public.enforce_syllabus_limits();

create or replace function public.apply_reminder_attempt_limit()
returns trigger
language plpgsql
as $$
declare
  allowed_attempts integer;
begin
  select p.max_quiz_attempts_per_cycle
    into allowed_attempts
  from public.profiles p
  where p.id = new.user_id;

  new.max_attempts := coalesce(allowed_attempts, 5);
  return new;
end;
$$;

drop trigger if exists reminders_apply_attempt_limit on public.reminders;

create trigger reminders_apply_attempt_limit
before insert on public.reminders
for each row
execute function public.apply_reminder_attempt_limit();

update public.profiles
set
  role = role,
  plan_code = plan_code,
  subscription_status = subscription_status;
