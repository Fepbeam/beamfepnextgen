-- Solomon 5.9.0: leaderboard is an independent XP-based service.
-- It deliberately reads reward_events/profiles, never score_events or game_rounds.

create or replace function public.get_solomon_xp_leaderboard(
  p_period text default 'weekly',
  p_user_id uuid default null
) returns jsonb
language sql
stable
security definer
set search_path = public
as $$
with weekly_xp as (
  select user_id, sum(xp)::bigint as points
  from public.reward_events
  where created_at >= now() - interval '7 days'
  group by user_id
),
base as (
  select
    p.id,
    coalesce(nullif(p.display_name, ''), 'ผู้เล่น Solomon') as display_name,
    case when p_period = 'weekly' then coalesce(w.points, 0) else p.total_xp end::bigint as points,
    p.total_xp,
    p.total_coins,
    p.total_stars,
    p.total_games,
    p.login_streak,
    (floor(sqrt(greatest(p.total_xp, 0)::numeric / 100)) + 1)::integer as level
  from public.profiles p
  left join weekly_xp w on w.user_id = p.id
),
ranked as (
  select b.*,
    row_number() over (order by b.points desc, b.display_name asc, b.id asc)::bigint as rank
  from base b
  where b.points > 0
)
select jsonb_build_object(
  'period', case when p_period = 'weekly' then 'weekly' else 'alltime' end,
  'entries', coalesce((
    select jsonb_agg(jsonb_build_object(
      'rank', r.rank,
      'userId', r.id,
      'name', r.display_name,
      'points', r.points,
      'xp', r.total_xp,
      'coins', r.total_coins,
      'level', r.level,
      'stars', r.total_stars,
      'games', r.total_games,
      'loginStreak', r.login_streak,
      'isMe', r.id = p_user_id
    ) order by r.rank)
    from (select * from ranked order by rank limit 100) r
  ), '[]'::jsonb),
  'me', (
    select jsonb_build_object(
      'rank', r.rank,
      'points', r.points,
      'xp', r.total_xp,
      'coins', r.total_coins,
      'level', r.level,
      'stars', r.total_stars,
      'games', r.total_games
    ) from ranked r where r.id = p_user_id
  ),
  'totalPlayers', (select count(*) from ranked),
  'updatedAt', now()
);
$$;

revoke all on function public.get_solomon_xp_leaderboard(text, uuid) from public, anon, authenticated;
grant execute on function public.get_solomon_xp_leaderboard(text, uuid) to service_role;
