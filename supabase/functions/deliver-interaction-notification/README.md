# Deliver like / comment / reply FCM via Supabase

Sends a push to topic `user_{recipientId}`. Same Firebase secrets as `deliver-episode-broadcast`.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\set_supabase_secrets.ps1
```

The script deploys both functions. To deploy only this one:

```powershell
& "C:\Users\CRIZMA MEGA STORE\Downloads\supabase.exe" functions deploy deliver-interaction-notification --no-verify-jwt --project-ref mgvsneoaiwwytwzpjjba
```

`--no-verify-jwt` is required because the app authenticates with Firebase ID tokens.

## Kinds

| kind | Recipient | Who can send |
|------|-----------|----------------|
| `like` | episode owner **or** article author | listener who liked |
| `comment` | episode owner **or** article author | listener who reviewed / commented |
| `reply` | comment author | episode host |

For articles, send `articleId` (and omit `episodeId`). The function checks `articles/{articleId}.likedBy` or `.commentedBy`.
