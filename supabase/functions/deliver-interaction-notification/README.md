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
| `reply` | comment author | episode host, or the person who replied on an article |
| `challenge_invite` | opponent | host who created the duel |
| `challenge_accepted` | host | opponent who accepted |
| `challenge_declined` | host | opponent who declined |
| `challenge_cancelled` | opponent | host who cancelled |
| `challenge_completed` | the other duelist | participant after win / draw / time-up |
| `listener_cheer` | the boosted listener | sender of congrats / support / on fire / keep going |

For articles, send `articleId` (and omit `episodeId`). Likes and comments check `articles/{articleId}.likedBy` or `.commentedBy`. Article replies also send `commentId`; the function checks `articles/{articleId}/comments/{commentId}` and pushes to the `replyToUserId` on that comment.

For challenges, send `challengeId`. The function checks `listening_challenges/{challengeId}` and that the sender is a participant.

For listener boosts, send `cheerId`. The function checks `listener_cheers/{cheerId}` (`fromId` = sender, `toId` = recipient) and pushes to topic `user_{recipientId}`.
