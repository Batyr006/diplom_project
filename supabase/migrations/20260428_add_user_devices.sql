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

create index if not exists idx_user_devices_user_id on public.user_devices(user_id);
create index if not exists idx_user_devices_fcm_token on public.user_devices(fcm_token);

alter table public.user_devices enable row level security;

drop policy if exists "Users can manage own devices" on public.user_devices;
create policy "Users can manage own devices"
on public.user_devices
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);
