# Backend MVP

Minimal FastAPI backend for the server-side part of the app.

Current endpoints:

- `GET /health`
- `POST /api/v1/syllabus/process`
- `POST /api/v1/syllabus/extract-topics`
- `POST /api/v1/syllabus/ask`
- `GET /api/v1/syllabus/subject/{subject_id}`
- `GET /api/v1/syllabus/{record_id}`
- `DELETE /api/v1/syllabus/{record_id}`
- `POST /api/v1/ai/explain-topic`
- `POST /api/v1/ai/validate-subject`
- `POST /api/v1/ai/validate-topic`
- `POST /api/v1/ai/review-mistake`
- `POST /api/v1/quiz/generate`
- `POST /api/v1/quiz/submit`
- `GET /api/v1/subjects?user_id=...`
- `POST /api/v1/subjects`
- `PATCH /api/v1/subjects/{subject_id}`
- `DELETE /api/v1/subjects/{subject_id}?user_id=...`
- `GET /api/v1/topics?user_id=...&subject_id=...`
- `POST /api/v1/topics`
- `PATCH /api/v1/topics/{topic_id}`
- `DELETE /api/v1/topics/{topic_id}?user_id=...`
- `GET /api/v1/reminders?user_id=...`
- `POST /api/v1/reminders`
- `PATCH /api/v1/reminders/{reminder_id}`
- `POST /api/v1/reminders/dispatch-due`
- `GET /api/v1/results?user_id=...`

## Run

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

If you are already inside the `backend` directory, do not run:

```powershell
uvicorn backend.app.main:app --reload --host 0.0.0.0 --port 8000
```

That import path only works when Python starts from the project root. From `backend\`,
use `app.main:app`.

You can also use the helper script:

```powershell
.\start_backend.ps1
```

If the auto-reload watcher causes problems on Windows, run:

```powershell
.\start_backend.ps1 -NoReload
```

After startup, verify that the server is reachable:

```powershell
Invoke-WebRequest http://127.0.0.1:8000/health
Invoke-WebRequest http://<PC_IP>:8000/health
```

## `.env`

Fill:

- `AI_PROVIDER` (recommended explicit provider selector)
- `AI_API_KEY`
- `AI_MODEL`
- `AI_BASE_URL` (optional override; auto-filled for common hosted providers)
- `AI_TIMEOUT_SECONDS` (default `60`)
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `MIN_EXTRACTED_TEXT_CHARS` (default `120`)
- `FIREBASE_CREDENTIALS_PATH` for Firebase Admin push notifications
- `REMINDER_DISPATCH_TOKEN` for the cron endpoint that sends due reminder pushes
- `ENABLE_OCR_FALLBACK` (default `true`)
- `OCR_MAX_PAGES` (default `25`)
- `OCR_MAX_DOCX_IMAGES` (default `30`)
- `OCR_LANGUAGES` (default `rus+eng+kaz`)
- `TESSERACT_CMD` (optional explicit path to `tesseract.exe`)

Legacy compatibility:

- `AI_PROVIDER` is recommended. When omitted, the backend auto-detects the provider from
  `AI_API_KEY`, `AI_BASE_URL`, `AI_MODEL`, or legacy provider-specific env vars.
- `GEMINI_API_KEY` and `GEMINI_MODEL` are still accepted as fallbacks.
- `OPENROUTER_API_KEY` and `OPENROUTER_MODEL` are also accepted as fallbacks.
- `AI_PROVIDER=grok` is still auto-normalized for backward compatibility:
  if `AI_API_KEY` starts with `gsk_`, it is treated as `groq`; otherwise it is treated as `xai`.
- `gemini`, `openai`, `openrouter`, `groq`, and `xai` use a shared text-generation path; `anthropic` uses its own HTTP path.
- Syllabus runtime is legacy-only: new uploads are stored in `syllabus_files`, imported topics
  use `topics.source_file_id`, and the public `/api/v1/syllabus/*` contract stays unchanged.
- Syllabus topic extraction chunks large extracted texts before calling the configured primary
  model to reduce `Request too large` failures on smaller-context providers such as Groq-hosted
  Llama models.

Minimal examples:

```dotenv
AI_PROVIDER=gemini
AI_API_KEY=AIza...
AI_MODEL=gemini-2.5-flash
```

```dotenv
AI_PROVIDER=openrouter
AI_API_KEY=sk-or-...
AI_MODEL=meta-llama/llama-3.3-70b-instruct
```

```dotenv
AI_PROVIDER=groq
AI_API_KEY=gsk_...
AI_MODEL=llama-3.1-8b-instant
```

```dotenv
AI_PROVIDER=xai
AI_API_KEY=xai-...
AI_MODEL=grok-3-mini
```

```dotenv
AI_PROVIDER=openai
AI_API_KEY=sk-proj-...
AI_MODEL=gpt-4.1-mini
```

`SUPABASE_*` are required for persistence in Supabase. Without them, the backend can still:

- accept a syllabus file
- extract text
- extract topics with AI
- answer questions about a syllabus text

But saving `syllabus_files`, `quiz_attempts`, and `reminders` will not work.

SMTP is configured in Supabase Dashboard, not in this FastAPI app:
`Authentication -> Emails -> SMTP settings`. Confirmation and password reset emails
go through Supabase Auth.

To send real Firebase pushes for due reminders, configure `FIREBASE_CREDENTIALS_PATH`,
set `REMINDER_DISPATCH_TOKEN`, then call from cron:

```powershell
Invoke-WebRequest -Method POST http://127.0.0.1:8000/api/v1/reminders/dispatch-due `
  -Headers @{ "X-Reminder-Dispatch-Token" = "change-this-long-random-token" }
```

Admin push sending uses the same Firebase setup:

- targeted push: `POST /api/v1/admin/push/send` (`admin` or `superadmin`)
- broadcast push: `POST /api/v1/admin/push/broadcast` (`superadmin`)
- push status/device counts: `GET /api/v1/admin/push/status`
- history: `GET /api/v1/admin/push/history`

The Flutter app registers FCM tokens through `POST /api/v1/profile/device-token`
after login. Apply `supabase/migrations/20260503_add_notification_logs.sql` so
admin push history can be stored.

Syllabus notes:

- Runtime storage uses only `syllabus_files`.
- Imported syllabus topics are linked by `topics.source_file_id`.
- `syllabus_uploads` and `syllabus_candidate_topics` may still exist in the database, but new
  syllabus runtime data is no longer written there.
- Improved DOCX parsing and OCR fallback remain enabled in the legacy syllabus flow.
- Manual cleanup helpers are in `supabase/scripts/reset_app_data.sql` and
  `supabase/scripts/clear_syllabus_storage.sql`.

OCR notes:

- OCR fallback requires Tesseract OCR installed on the server machine.
- Python deps are already included in `requirements.txt` (`pytesseract`, `Pillow`).
- If `tesseract` is not in PATH, set `TESSERACT_CMD` in `backend/.env`.

## Contracts

### `POST /api/v1/syllabus/process`

`multipart/form-data`

- `file`: syllabus file
- `subject_title`: subject title
- `subject_id`: optional
- `user_id`: optional
- `language`: optional, default `ru`

### `POST /api/v1/syllabus/extract-topics`

`application/json`

```json
{
  "subject_title": "Mathematics",
  "syllabus_text": "Weeks 1-2: limits...",
  "language": "ru",
  "record_id": "optional-record-id"
}
```

### `POST /api/v1/quiz/submit`

`application/json`

```json
{
  "user_id": "uuid",
  "subject_id": "uuid",
  "topic_id": "uuid",
  "difficulty": "normal",
  "correct_answers": 4,
  "answers": [
    {
      "question_order": 1,
      "question_text": "Question text",
      "options": ["A", "B", "C", "D"],
      "selected_index": 0,
      "correct_index": 1
    }
  ]
}
```
