# Deliver episode broadcast (FCM) via Supabase Edge Function

Replaces the paid Firebase Cloud Function trigger on `notification_broadcasts`.

## 1. Create / link a Supabase project

```bash
npx supabase login
npx supabase link --project-ref YOUR_PROJECT_REF
```

## 2. Set secrets (Windows)

From the repo root, with `serviceAccount.json` present:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\set_supabase_secrets.ps1
```

Or manually:

```powershell
& "C:\Users\CRIZMA MEGA STORE\Downloads\supabase.exe" secrets set --env-file ".env.supabase.secrets" --project-ref mgvsneoaiwwytwzpjjba
```

Required secrets:

| Secret | Value |
|--------|--------|
| `FIREBASE_SERVICE_ACCOUNT_JSON` | Full contents of `serviceAccount.json` |
| `FIREBASE_WEB_API_KEY` | Firebase Web API key |
| `FIREBASE_PROJECT_ID` | `liste-2556d` |

Then deploy (also done by the script):

```powershell
& "C:\Users\CRIZMA MEGA STORE\Downloads\supabase.exe" functions deploy deliver-episode-broadcast --no-verify-jwt --project-ref mgvsneoaiwwytwzpjjba
```

`--no-verify-jwt` is required because the app authenticates with **Firebase ID tokens**, not Supabase Auth. The function verifies the Firebase token itself.

## 4. Configure the Flutter app

```bash
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

Or add the same defines to your IDE run configuration / CI.

## Flow

1. Talker taps **Announce** → app writes a `pending` doc in Firestore (quota enforced).
2. App calls `deliver-episode-broadcast` with `{ broadcastId }` + Firebase ID token.
3. Edge function verifies the talker, sends FCM to topic `all_users`, marks the doc `sent`.
