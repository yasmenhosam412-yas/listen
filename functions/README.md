# Cloud Functions (optional) + Cloudinary cleanup

This project targets the **Firebase Spark (free)** plan.

UGC safety does **not** require Cloud Functions:

| Feature | Spark implementation |
|---------|----------------------|
| Report / Block | Client + `firestore.rules` |
| Account deletion (Auth + Firestore) | Client cleanup, then `user.delete()` |
| Moderator remove/dismiss | Client writes; rules require `users/{uid}.role` = `moderator` or `admin` |

## Cloudinary media cleanup (not possible securely on Spark client)

Uploads use **unsigned** upload presets (`sounds` / `videos`) via `CloudinaryService`.
The Flutter app only stores `secure_url` strings in Firestore — **no API secret**.

- Client-side Cloudinary destroy with the API secret is **insecure** and must not be added.
- Completing media deletion requires a **trusted server** with the Cloudinary API secret
  (Cloud Functions on **Blaze**, Cloud Run, or another backend).
- Until then, account deletion removes Auth + Firestore ownership records but
  **Cloudinary blobs may remain** (orphan media). Document this honestly to App Review.

Suggested Blaze approach later:
1. On publish, persist `cloudinaryPublicId` (+ resource type) next to `mediaUrl` / `imageUrl`.
2. Callable/admin job deletes those public IDs with Admin API, then deletes Auth.

## Grant a moderator (Console)

1. Open Firestore → `users` → select the moderator’s document  
2. Add field `role` (string) = `moderator`  
3. Never let the app set this field (rules block client role changes)

## Deploy later (do not run from the agent)

```bash
firebase deploy --only firestore:rules,firestore:indexes
firebase deploy --only hosting
# Blaze only:
# firebase deploy --only functions
```

## Rules emulator tests

```bash
cd test/firestore-rules
npm install
npm test
```
