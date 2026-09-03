# generate-story-audio

Converts Arabic story text to MP3 with ElevenLabs, stores the file in
Supabase Storage (`story-audio/stories/{storyId}.mp3`), and updates
`stories.audio_url` / `stories.audio_duration`.

The ElevenLabs API key stays in Supabase Secrets. Flutter never calls
ElevenLabs directly.

```
Flutter → generate-story-audio → ElevenLabs TTS → MP3
       → Supabase Storage story-audio/stories/{storyId}.mp3
       → stories.audio_url / audio_duration
```

## 1. SQL

Run `supabase/migrations/20260903120000_stories_audio.sql` in the
Supabase SQL editor (or `npx supabase db push`).

## 2. Secrets

Do **not** put the real key in Flutter, Git, or this repo. Set it on the
project:

```powershell
npx supabase secrets set ELEVENLABS_API_KEY=YOUR_REAL_KEY --project-ref mgvsneoaiwwytwzpjjba
```

Optional:

```powershell
npx supabase secrets set ELEVENLABS_DEFAULT_VOICE_ID=YOUR_VOICE_ID --project-ref mgvsneoaiwwytwzpjjba
npx supabase secrets set STORY_ADMIN_EMAILS=you@example.com --project-ref mgvsneoaiwwytwzpjjba
```

`FIREBASE_WEB_API_KEY` is already required by the other Edge Functions.

If `STORY_ADMIN_EMAILS` is empty, any signed-in Firebase user can generate
audio (useful for first tests). Restrict it before production.

Restrict the Flutter admin tile the same way:

```powershell
flutter run --dart-define=STORY_ADMIN_EMAILS=you@example.com
```

## 3. Deploy

```powershell
npx supabase functions deploy generate-story-audio --no-verify-jwt --project-ref mgvsneoaiwwytwzpjjba
```

`--no-verify-jwt` is required because the app authenticates with Firebase
ID tokens. The function verifies the token itself.

Long stories can exceed the default Edge Function wall-clock limit
(about 150s on free plans, 400s on paid). Split very long books or
upgrade the plan if generation times out.

## 4. Test from the app

1. Sign in with an allowed admin email.
2. Settings → Story audio.
3. Tap **Upload book** and choose `.txt`, `.md`, `.html`, or `.pdf`.
4. Review the extracted text, then tap **Generate Audio**.
5. Long books are generated in small batches; the card shows `3 / 20`.
6. Confirm `stories.audio_url` and play `story-audio/stories/{storyId}.mp3`.

PDF files must contain real text (not scanned images) and stay under ~3.5MB.
For large or image-only PDFs, export as `.txt` first.

Redeploy `generate-story-audio` after pulling these changes so batch
generation and PDF extract work.

## 5. ElevenLabs

1. Create an API key in the ElevenLabs dashboard (do not commit it).
2. Use model `eleven_multilingual_v2` (Arabic + story quality). Output is
   `mp3_44100_128`.
3. Pick a **multilingual** voice that handles Arabic, copy its Voice ID,
   and paste it in the admin editor. The in-app default
   (`9SPZl4Mlgwj7QT4gVprb`) is the in-app default; override per story if needed.
4. Texts longer than ~4500 characters are split on sentence boundaries
   and stitched into one MP3.
