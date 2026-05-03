create table if not exists public.notification_logs (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid references auth.users(id) on delete set null,
  target_user_id text not null,
  title text not null,
  body text not null,
  sent_count integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists idx_notification_logs_created_at
  on public.notification_logs(created_at desc);

create index if not exists idx_notification_logs_sender_id
  on public.notification_logs(sender_id);

alter table public.notification_logs enable row level security;
