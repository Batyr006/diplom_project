alter table public.profiles
  add column if not exists language_code text not null default 'ru';

alter table public.profiles
  add column if not exists theme_mode text not null default 'system';

alter table public.profiles
  add column if not exists notifications_enabled boolean not null default true;
