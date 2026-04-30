-- Run manually in the Supabase SQL Editor after reset_app_data.sql if you want
-- to remove orphaned files from the syllabus storage bucket.
-- This removes objects only from the "syllabus-files" bucket.

begin;

delete from storage.objects
where bucket_id = 'syllabus-files';

commit;
