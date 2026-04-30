-- Run manually in the Supabase SQL Editor after reset_app_data.sql if you want
-- to remove orphaned files from app storage buckets.
-- This removes objects from "syllabus-files" and "profile-avatars".

begin;

delete from storage.objects
where bucket_id in ('syllabus-files', 'profile-avatars');

commit;
