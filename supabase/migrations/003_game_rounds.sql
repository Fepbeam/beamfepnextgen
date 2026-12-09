create table if not exists public.game_rounds (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 questions jsonb not null,
 answers jsonb not null default '[]'::jsonb,
 level text not null, subject text not null, difficulty text not null,
 streak_at_start integer not null default 0,
 created_at timestamptz not null default now(),
 expires_at timestamptz not null default now()+interval '1 hour'
);
alter table public.game_rounds enable row level security;
-- No direct client access. Edge Function uses service role.
