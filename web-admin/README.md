# My App Admin

Next.js admin panel for monitoring users/activity and sending Firebase push notifications.

## Run

```powershell
cd web-admin
npm run dev
```

Open `http://localhost:3000`.

## Environment

`NEXT_PUBLIC_API_URL` must point to the FastAPI API prefix:

```dotenv
NEXT_PUBLIC_API_URL=http://127.0.0.1:8000/api/v1
```

Login with a backend account whose `profiles.role` is `admin` or `superadmin`.
Broadcast push requires `superadmin`; targeted push requires `admin` or `superadmin`.

## Push prerequisites

1. Apply Supabase migrations, including `20260503_add_notification_logs.sql`.
2. Set `FIREBASE_CREDENTIALS_PATH` in `backend/.env` to a Firebase service account JSON.
3. Start the backend.
4. Open the Flutter app and login once so the FCM token is registered in `user_devices`.
5. Send a targeted push from this admin panel.
