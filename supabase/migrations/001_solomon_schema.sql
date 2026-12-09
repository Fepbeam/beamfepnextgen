-- Solomon free-tier Supabase schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null default '',
 total_stars bigint not null default 0 check(total_stars>=0),
 current_streak integer not null default 0,
 best_streak integer not null default 0,
 total_games integer not null default 0,
 total_correct bigint not null default 0,
 total_questions bigint not null default 0,
 created_at timestamptz not null default now()
);
create table if not exists public.score_events (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 stars integer not null check(stars>=0),
 level text not null,
 subject text not null,
 difficulty text not null,
 correct integer not null,
 total integer not null,
 created_at timestamptz not null default now()
);
create index if not exists score_events_created_idx on public.score_events(created_at desc);
create index if not exists score_events_user_idx on public.score_events(user_id);
create table if not exists public.questions (
 id text primary key, level text not null, subject text not null, difficulty text not null,
 q text not null, opts jsonb not null, answer integer not null, why text not null
);
alter table public.profiles enable row level security;
alter table public.score_events enable row level security;
alter table public.questions enable row level security;
drop policy if exists "profiles readable for leaderboard" on public.profiles;
create policy "profiles readable for leaderboard" on public.profiles for select to anon, authenticated using (true);
drop policy if exists "users read own score events" on public.score_events;
create policy "users read own score events" on public.score_events for select to authenticated using (auth.uid()=user_id);
drop policy if exists "questions public read" on public.questions;
create policy "questions public read" on public.questions for select to anon, authenticated using (true);
-- No client-side INSERT/UPDATE policies: score writes happen only in Edge Function using service role.
create or replace function public.handle_new_solomon_user()
returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,display_name)
 values(new.id,coalesce(new.raw_user_meta_data->>'display_name',split_part(new.email,'@',1)))
 on conflict(id) do nothing;
 return new;
end; $$;
drop trigger if exists on_solomon_user_created on auth.users;
create trigger on_solomon_user_created after insert on auth.users
for each row execute procedure public.handle_new_solomon_user();
