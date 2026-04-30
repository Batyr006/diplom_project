# Backend Migration Map

This file tracks:

- how to run frontend and backend separately
- which Flutter services still perform backend-like work
- how the migration is split into Part 1 and Part 2

## How To Run

### Backend

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Fill `backend/.env`:

- `AI_API_KEY`
- `AI_MODEL`
- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`

### Frontend

```powershell
flutter pub get
flutter run `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY `
  --dart-define=BACKEND_BASE_URL=http://127.0.0.1:8000
```

For Android emulator use:

```text
http://10.0.2.2:8000
```

For a real phone on Wi-Fi use your computer's local IP:

```text
http://192.168.x.x:8000
```

For a real Android phone over USB:

```powershell
adb reverse tcp:8000 tcp:8000
```

Then you can keep:

```text
http://127.0.0.1:8000
```

## Already Moved

- `backend/` exists and contains the first FastAPI application layer
- `lib/services/ai/ai_explain_service.dart` -> backend
- `lib/services/ai/ai_subject_service.dart` -> backend
- `lib/services/ai/ai_topic_service.dart` -> backend
- `lib/services/ai/ai_quiz_review_service.dart` -> backend
- `lib/services/ai/ai_syllabus_service.dart` -> backend
- `lib/services/quiz/quiz_service.dart` -> backend
- `lib/services/quiz/quiz_attempt_service.dart` -> backend
- `lib/services/reminders/reminders_service.dart` -> backend
- `lib/services/results/results_service.dart` -> backend
- `lib/services/profile/profile_service.dart` -> backend sync
- `lib/services/settings/settings_service.dart` -> backend sync
- `lib/services/subjects/subjects_service.dart` -> backend
- `lib/services/topics/topics_service.dart` -> backend
- `lib/services/syllabus/syllabus_file_service.dart`
  - upload
  - processing
  - topic extraction
  - list by subject
  - delete
- `lib/services/syllabus/syllabus_text_extractor.dart` removed from Flutter

## Part 1

Goal:

- move roughly the first 50% of backend logic out of Flutter
- remove AI/file-processing/business logic from the client
- temporarily keep auth and CRUD through Supabase in Flutter

At this stage Flutter may still use `supabase_flutter` directly.

## Part 2

Goal:

- fully separate frontend and backend
- Flutter talks only to FastAPI
- FastAPI talks to Supabase

After Part 2 there should be no direct table access from Flutter.

## Remaining For Part 2

- `lib/services/auth/auth_service.dart`
- `lib/services/api/supabase_client.dart`

These still use direct Supabase access and are the next layer to migrate.

## Recommended Order

1. `syllabus` domain
2. `quiz` generation and submit
3. `subjects` and `topics`
4. `results`
5. `reminders`
6. `auth` and `profile/settings`
7. remove direct Supabase access from Flutter completely
