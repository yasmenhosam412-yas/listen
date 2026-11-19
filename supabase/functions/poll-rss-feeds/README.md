# Poll RSS feeds → notify followers

Background job that checks talker RSS feeds registered in Firestore `rss_feeds/{uid}` and pushes new episodes to FCM topic `talker_{uid}`.

## Deploy

```powershell
& "C:\Users\CRIZMA MEGA STORE\Downloads\supabase.exe" functions deploy poll-rss-feeds --no-verify-jwt --project-ref mgvsneoaiwwytwzpjjba
```

## Secret

```powershell
& "C:\Users\CRIZMA MEGA STORE\Downloads\supabase.exe" secrets set RSS_POLL_CRON_SECRET="your-long-random-secret" --project-ref mgvsneoaiwwytwzpjjba
```

Also needs the same Firebase secrets as `deliver-episode-broadcast` (`FIREBASE_SERVICE_ACCOUNT_JSON`, `FIREBASE_PROJECT_ID`).

## Schedule (every 30 minutes)

In Supabase Dashboard → Edge Functions → `poll-rss-feeds` → Schedules, or use an external cron:

```bash
curl -X POST "https://mgvsneoaiwwytwzpjjba.supabase.co/functions/v1/poll-rss-feeds" \
  -H "x-cron-secret: your-long-random-secret"
```

## Behavior

1. First seen feed → bootstrap cursor only (no historical spam).
2. Later polls → notify up to 5 newer items to followers.
3. Dedupes via `notification_broadcasts/{uid}_{episodeUuid}_publish`.
