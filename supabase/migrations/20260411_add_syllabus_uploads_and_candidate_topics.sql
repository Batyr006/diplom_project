-- Normalized syllabus import flow:
-- 1) uploads are stored in public.syllabus_uploads
-- 2) AI-extracted candidate topics are stored in public.syllabus_candidate_topics
-- 3) confirmed topics are inserted into public.topics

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

alter table public.topics
  add column if not exists source_upload_id uuid references public.syllabus_uploads(id) on delete set null;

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

create index if not exists idx_syllabus_uploads_user_id
  on public.syllabus_uploads(user_id);

create index if not exists idx_syllabus_uploads_subject_id
  on public.syllabus_uploads(subject_id);

create index if not exists idx_syllabus_uploads_user_active
  on public.syllabus_uploads(user_id, is_active);

create index if not exists idx_topics_source_upload_id
  on public.topics(source_upload_id);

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

create or replace function public.enforce_syllabus_upload_limits()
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
  from public.syllabus_uploads su
  where su.user_id = new.user_id
    and su.is_active = true
    and coalesce(su.status, '') <> 'deleted'
    and su.deleted_at is null;

  if current_active >= allowed_active then
    raise exception 'Active syllabus limit reached for current plan';
  end if;

  return new;
end;
$$;

drop trigger if exists syllabus_uploads_enforce_limit on public.syllabus_uploads;

create trigger syllabus_uploads_enforce_limit
before insert on public.syllabus_uploads
for each row
execute function public.enforce_syllabus_upload_limits();

alter table public.syllabus_uploads enable row level security;
alter table public.syllabus_candidate_topics enable row level security;

alter table public.syllabus_uploads force row level security;
alter table public.syllabus_candidate_topics force row level security;

drop policy if exists "Users manage own syllabus uploads" on public.syllabus_uploads;

create policy "Users manage own syllabus uploads"
on public.syllabus_uploads
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage own syllabus candidate topics" on public.syllabus_candidate_topics;

create policy "Users manage own syllabus candidate topics"
on public.syllabus_candidate_topics
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);
