-- Run manually in the Supabase SQL Editor.
-- This clears application data only.
-- It does NOT delete auth.users or public.profiles.

begin;

truncate table
  public.study_events,
  public.topic_progress,
  public.quiz_attempt_answers,
  public.quiz_attempts,
  public.reminders,
  public.topics,
  public.syllabus_candidate_topics,
  public.syllabus_uploads,
  public.syllabus_files,
  public.subjects,
  public.user_devices,
  public.reminder_preferences,
  public.user_settings,
  public.profile_details
restart identity cascade;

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

commit;
