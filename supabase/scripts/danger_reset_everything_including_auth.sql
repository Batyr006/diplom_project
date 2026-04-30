-- DANGER: run manually only when you intentionally want a clean project.
-- This deletes storage objects, all app data, profiles, and auth.users.
-- After this, run supabase/bootstrap_new_project.sql to recreate the schema
-- if you dropped tables instead of only truncating data.

begin;

delete from storage.objects
where bucket_id in ('syllabus-files', 'profile-avatars');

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
  public.profile_details,
  public.profiles
restart identity cascade;

delete from auth.users;

commit;
