-- Weekly and all-time leaderboard aggregation. Executed only by the Edge Function service role.
create or replace function public.get_solomon_leaderboard(
  p_period text default 'weekly',
  p_user_id uuid default null
)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
with score_totals as (
  select
    e.user_id,
    sum(e.stars)::bigint as points,
    count(*)::bigint as games,
    coalesce(sum(e.correct), 0)::bigint as correct,
    coalesce(sum(e.total), 0)::bigint as total
  from public.score_events e
  where p_period = 'weekly'
    and e.created_at >= date_trunc('week', now())
  group by e.user_id
),
base as (
  select
    p.id,
    p.display_name,
    case when p_period = 'weekly' then coalesce(s.points, 0) else p.total_stars end::bigint as points,
    case when p_period = 'weekly' then coalesce(s.games, 0) else p.total_games end::bigint as games,
    case when p_period = 'weekly' then coalesce(s.correct, 0) else p.total_correct end::bigint as correct,
    case when p_period = 'weekly' then coalesce(s.total, 0) else p.total_questions end::bigint as total
  from public.profiles p
  left join score_totals s on s.user_id = p.id
),
ranked as (
  select b.*, row_number() over(order by b.points desc, b.display_name asc, b.id asc)::bigint as rank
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
      'stars', r.points,
      'points', r.points,
      'games', r.games,
      'correct', r.correct,
      'total', r.total,
      'isMe', r.id = p_user_id
    ) order by r.rank)
    from (select * from ranked order by rank limit 100) r
  ), '[]'::jsonb),
  'me', (
    select jsonb_build_object(
      'rank', r.rank,
      'points', r.points,
      'stars', r.points,
      'games', r.games,
      'correct', r.correct,
      'total', r.total
    ) from ranked r where r.id = p_user_id
  ),
  'totalPlayers', (select count(*) from ranked),
  'updatedAt', now()
);
$$;

revoke all on function public.get_solomon_leaderboard(text, uuid) from public, anon, authenticated;
grant execute on function public.get_solomon_leaderboard(text, uuid) to service_role;
