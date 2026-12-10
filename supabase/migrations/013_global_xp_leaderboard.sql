-- Dedicated global leaderboard: registered profiles ranked by lifetime EXP only.
create or replace function public.get_solomon_xp_leaderboard()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
with ranked as (
  select
    p.id,
    coalesce(nullif(trim(p.display_name), ''), 'ผู้ใช้งาน') as display_name,
    coalesce(p.total_xp, 0)::bigint as total_xp,
    row_number() over (
      order by coalesce(p.total_xp, 0) desc,
               coalesce(nullif(trim(p.display_name), ''), 'ผู้ใช้งาน') asc,
               p.id asc
    )::bigint as rank
  from public.profiles p
)
select jsonb_build_object(
  'entries', coalesce((
    select jsonb_agg(jsonb_build_object(
      'rank', r.rank,
      'name', r.display_name,
      'totalXp', r.total_xp
    ) order by r.rank)
    from (select * from ranked order by rank limit 500) r
  ), '[]'::jsonb),
  'totalPlayers', (select count(*) from ranked),
  'updatedAt', now()
);
$$;

revoke all on function public.get_solomon_xp_leaderboard() from public, anon, authenticated;
grant execute on function public.get_solomon_xp_leaderboard() to service_role;
