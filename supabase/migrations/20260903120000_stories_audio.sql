-- Arabic stories + generated ElevenLabs audio.
create table if not exists public.stories (
  id text primary key,
  title text not null default '',
  text text not null default '',
  voice_id text,
  audio_url text,
  audio_duration numeric,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.stories add column if not exists title text not null default '';
alter table public.stories add column if not exists text text not null default '';
alter table public.stories add column if not exists voice_id text;
alter table public.stories add column if not exists audio_url text;
alter table public.stories add column if not exists audio_duration numeric;
alter table public.stories add column if not exists created_at timestamptz not null default now();
alter table public.stories add column if not exists updated_at timestamptz not null default now();

create index if not exists stories_updated_at_idx
  on public.stories (updated_at desc);

alter table public.stories enable row level security;

drop policy if exists stories_select_authenticated on public.stories;
create policy stories_select_authenticated
  on public.stories
  for select
  to anon, authenticated
  using (true);

-- Writes go through the Edge Function (service role).

insert into storage.buckets (id, name, public)
values ('story-audio', 'story-audio', true)
on conflict (id) do update
set public = true;

drop policy if exists story_audio_public_read on storage.objects;
create policy story_audio_public_read
  on storage.objects
  for select
  to anon, authenticated
  using (bucket_id = 'story-audio');
