-- Enable live leaderboard refreshes when a player's aggregate profile changes.
-- The existing public SELECT policy on profiles is required for anon/authenticated
-- Realtime postgres_changes subscribers to receive these events.
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'profiles'
  ) then
    alter publication supabase_realtime add table public.profiles;
  end if;
end
$$;
