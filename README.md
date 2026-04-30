# my_app

## Local run

Run backend and Flutter separately.

### Backend

```powershell
cd backend
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Flutter over USB

```powershell
adb reverse tcp:8000 tcp:8000
flutter pub get
flutter run --dart-define=BACKEND_BASE_URL=http://127.0.0.1:8000
```

### Flutter over Wi-Fi

```powershell
flutter pub get
flutter run --dart-define=BACKEND_BASE_URL=http://192.168.1.15:8000
```

Backend uses these values from `backend/.env`:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`

Important:

- Flutter now talks only to the backend.
- `SUPABASE_ANON_KEY` is still required in `backend/.env` because the backend uses Supabase Auth APIs.
- `SUPABASE_SERVICE_ROLE_KEY` must stay server-only (`sb_secret_...` or legacy `service_role` JWT).
