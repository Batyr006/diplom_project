-- Strong user data isolation for all app tables.
-- Run this in Supabase SQL Editor to prevent one user from seeing another user's data.

alter table public.profiles enable row level security;
alter table public.subjects enable row level security;
alter table public.topics enable row level security;
alter table public.syllabus_files enable row level security;
alter table public.reminders enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.quiz_attempt_answers enable row level security;

alter table public.profiles force row level security;
alter table public.subjects force row level security;
alter table public.topics force row level security;
alter table public.syllabus_files force row level security;
alter table public.reminders force row level security;
alter table public.quiz_attempts force row level security;
alter table public.quiz_attempt_answers force row level security;

drop policy if exists profiles_select_own on public.profiles;
drop policy if exists profiles_insert_own on public.profiles;
drop policy if exists profiles_update_own on public.profiles;

create policy profiles_select_own
on public.profiles
for select
to authenticated
using (auth.uid() = id);

create policy profiles_insert_own
on public.profiles
for insert
to authenticated
with check (auth.uid() = id);

create policy profiles_update_own
on public.profiles
for update
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

drop policy if exists "Users manage own subjects" on public.subjects;

create policy "Users manage own subjects"
on public.subjects
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage own topics" on public.topics;

create policy "Users manage own topics"
on public.topics
for all
to authenticated
using (
  exists (
    select 1
    from public.subjects s
    where s.id = topics.subject_id
      and s.user_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.subjects s
    where s.id = topics.subject_id
      and s.user_id = auth.uid()
  )
);

drop policy if exists "Users manage own syllabus files" on public.syllabus_files;

create policy "Users manage own syllabus files"
on public.syllabus_files
for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users can view own reminders" on public.reminders;
drop policy if exists "Users can insert own reminders" on public.reminders;
drop policy if exists "Users can update own reminders" on public.reminders;
drop policy if exists "Users can delete own reminders" on public.reminders;

create policy "Users can view own reminders"
on public.reminders
for select
to authenticated
using (auth.uid() = user_id);

create policy "Users can insert own reminders"
on public.reminders
for insert
to authenticated
with check (auth.uid() = user_id);

create policy "Users can update own reminders"
on public.reminders
for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create policy "Users can delete own reminders"
on public.reminders
for delete
to authenticated
using (auth.uid() = user_id);

drop policy if exists "Users can view own quiz attempts" on public.quiz_attempts;
drop policy if exists "Users can insert own quiz attempts" on public.quiz_attempts;
drop policy if exists "Users can delete own quiz attempts" on public.quiz_attempts;

create policy "Users can view own quiz attempts"
on public.quiz_attempts
for select
to authenticated
using (auth.uid() = user_id);

create policy "Users can insert own quiz attempts"
on public.quiz_attempts
for insert
to authenticated
with check (auth.uid() = user_id);

create policy "Users can delete own quiz attempts"
on public.quiz_attempts
for delete
to authenticated
using (auth.uid() = user_id);

drop policy if exists "Users can view own quiz answers" on public.quiz_attempt_answers;
drop policy if exists "Users can insert own quiz answers" on public.quiz_attempt_answers;
drop policy if exists "Users can delete own quiz answers" on public.quiz_attempt_answers;

create policy "Users can view own quiz answers"
on public.quiz_attempt_answers
for select
to authenticated
using (
  exists (
    select 1
    from public.quiz_attempts qa
    where qa.id = quiz_attempt_answers.attempt_id
      and qa.user_id = auth.uid()
  )
);

create policy "Users can insert own quiz answers"
on public.quiz_attempt_answers
for insert
to authenticated
with check (
  exists (
    select 1
    from public.quiz_attempts qa
    where qa.id = quiz_attempt_answers.attempt_id
      and qa.user_id = auth.uid()
  )
);

create policy "Users can delete own quiz answers"
on public.quiz_attempt_answers
for delete
to authenticated
using (
  exists (
    select 1
    from public.quiz_attempts qa
    where qa.id = quiz_attempt_answers.attempt_id
      and qa.user_id = auth.uid()
  )
);
