-- Solomon gamification: server-verified XP, coins, daily streaks, quests and sessions.
-- Run once in Supabase SQL Editor after migrations 001-004.

alter table public.profiles
  add column if not exists total_xp bigint not null default 0 check (total_xp >= 0),
  add column if not exists total_coins bigint not null default 0 check (total_coins >= 0),
  add column if not exists last_checkin_date date,
  add column if not exists login_streak integer not null default 0,
  add column if not exists best_login_streak integer not null default 0,
  add column if not exists focus_minutes_total bigint not null default 0,
  add column if not exists calm_minutes_total bigint not null default 0;

alter table public.game_rounds
  add column if not exists game_type text not null default 'star'
  check (game_type in ('star','quiz'));

create table if not exists public.reward_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  event_key text not null,
  event_type text not null,
  xp integer not null default 0 check (xp >= 0),
  coins integer not null default 0 check (coins >= 0),
  stars integer not null default 0 check (stars >= 0),
  created_at timestamptz not null default now(),
  unique (user_id, event_key)
);
create index if not exists reward_events_user_created_idx
  on public.reward_events(user_id, created_at desc);

create table if not exists public.daily_activity (
  user_id uuid not null references auth.users(id) on delete cascade,
  activity_date date not null,
  focus_minutes integer not null default 0,
  calm_minutes integer not null default 0,
  quiz_correct integer not null default 0,
  game_rounds_completed integer not null default 0,
  quiz_rounds_completed integer not null default 0,
  mood_entries integer not null default 0,
  primary key (user_id, activity_date)
);

create table if not exists public.activity_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  session_type text not null check (session_type in ('focus','calm')),
  target_seconds integer not null check (target_seconds between 60 and 10800),
  status text not null default 'started' check (status in ('started','completed','abandoned')),
  started_at timestamptz not null default now(),
  completed_at timestamptz
);
create index if not exists activity_sessions_user_started_idx
  on public.activity_sessions(user_id, started_at desc);

create table if not exists public.daily_checkins (
  user_id uuid not null references auth.users(id) on delete cascade,
  checkin_date date not null,
  streak integer not null,
  xp integer not null,
  coins integer not null,
  created_at timestamptz not null default now(),
  primary key (user_id, checkin_date)
);

create table if not exists public.daily_quest_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  quest_date date not null,
  quest_key text not null,
  xp integer not null,
  coins integer not null,
  claimed_at timestamptz not null default now(),
  primary key (user_id, quest_date, quest_key)
);

alter table public.reward_events enable row level security;
alter table public.daily_activity enable row level security;
alter table public.activity_sessions enable row level security;
alter table public.daily_checkins enable row level security;
alter table public.daily_quest_claims enable row level security;
-- These tables intentionally have no client write/read policies. The Edge Function
-- accesses them through the service role after validating the user's access token.

create or replace function public.apply_solomon_reward(
  p_user_id uuid,
  p_event_key text,
  p_event_type text,
  p_xp integer default 0,
  p_coins integer default 0,
  p_activity_type text default null,
  p_amount integer default 0
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_inserted uuid;
  v_profile public.profiles%rowtype;
  v_date date := (now() at time zone 'Asia/Bangkok')::date;
begin
  if p_xp < 0 or p_coins < 0 or p_amount < 0 then
    raise exception 'Invalid reward amount';
  end if;

  insert into public.reward_events(user_id,event_key,event_type,xp,coins)
  values(p_user_id,p_event_key,p_event_type,p_xp,p_coins)
  on conflict(user_id,event_key) do nothing
  returning id into v_inserted;

  if v_inserted is null then
    select * into v_profile from public.profiles where id=p_user_id;
    return jsonb_build_object(
      'applied',false,'xpEarned',0,'coinsEarned',0,
      'stats',jsonb_build_object(
        'totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
        'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1,
        'loginStreak',v_profile.login_streak
      )
    );
  end if;

  if p_activity_type in ('quiz_correct','game_completed','quiz_completed','mood') then
    insert into public.daily_activity(user_id,activity_date,quiz_correct,game_rounds_completed,quiz_rounds_completed,mood_entries)
    values(
      p_user_id,v_date,
      case when p_activity_type='quiz_correct' then p_amount else 0 end,
      case when p_activity_type='game_completed' then p_amount else 0 end,
      case when p_activity_type='quiz_completed' then p_amount else 0 end,
      case when p_activity_type='mood' then p_amount else 0 end
    )
    on conflict(user_id,activity_date) do update set
      quiz_correct=public.daily_activity.quiz_correct+excluded.quiz_correct,
      game_rounds_completed=public.daily_activity.game_rounds_completed+excluded.game_rounds_completed,
      quiz_rounds_completed=public.daily_activity.quiz_rounds_completed+excluded.quiz_rounds_completed,
      mood_entries=public.daily_activity.mood_entries+excluded.mood_entries;
  end if;

  update public.profiles
  set total_xp=total_xp+p_xp,total_coins=total_coins+p_coins
  where id=p_user_id
  returning * into v_profile;

  return jsonb_build_object(
    'applied',true,'xpEarned',p_xp,'coinsEarned',p_coins,
    'stats',jsonb_build_object(
      'totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
      'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1,
      'loginStreak',v_profile.login_streak
    )
  );
end;
$$;

create or replace function public.complete_solomon_session(
  p_user_id uuid,
  p_session_id uuid
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_session public.activity_sessions%rowtype;
  v_profile public.profiles%rowtype;
  v_date date := (now() at time zone 'Asia/Bangkok')::date;
  v_minutes integer;
  v_before integer := 0;
  v_after integer := 0;
  v_base_xp integer;
  v_base_coins integer;
  v_bonus_xp integer := 0;
  v_bonus_coins integer := 0;
  v_target integer;
  v_milestones integer[];
  v_milestone_xp integer;
  v_milestone_coins integer;
  v_milestone_event uuid;
  v_awarded_milestones integer[] := array[]::integer[];
  v_claimed uuid;
  v_elapsed numeric;
begin
  select * into v_session from public.activity_sessions
  where id=p_session_id and user_id=p_user_id
  for update;

  if not found then
    return jsonb_build_object('ok',false,'error','ไม่พบช่วงกิจกรรมนี้');
  end if;
  if v_session.status='completed' then
    select * into v_profile from public.profiles where id=p_user_id;
    return jsonb_build_object('ok',true,'applied',false,'xpEarned',0,'coinsEarned',0,
      'stats',jsonb_build_object('totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
        'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1));
  end if;
  if v_session.status<>'started' then
    return jsonb_build_object('ok',false,'error','ช่วงกิจกรรมนี้ถูกยกเลิกแล้ว');
  end if;

  v_elapsed := extract(epoch from (now()-v_session.started_at));
  if v_elapsed < v_session.target_seconds * 0.90 then
    return jsonb_build_object('ok',false,'error','ยังใช้เวลาไม่ครบตามเป้าหมาย');
  end if;

  v_minutes := greatest(1,round(v_session.target_seconds/60.0));
  insert into public.daily_activity(user_id,activity_date)
  values(p_user_id,v_date) on conflict(user_id,activity_date) do nothing;
  select case when v_session.session_type='focus' then focus_minutes else calm_minutes end
    into v_before
  from public.daily_activity where user_id=p_user_id and activity_date=v_date for update;

  if v_session.session_type='focus' then
    v_after := v_before+v_minutes;
    v_base_xp := v_minutes*2;
    v_base_coins := floor(v_minutes/10.0);
    v_milestones := array[25,50,120];
    update public.daily_activity set focus_minutes=focus_minutes+v_minutes
      where user_id=p_user_id and activity_date=v_date;
  else
    v_after := v_before+v_minutes;
    v_base_xp := floor(v_minutes/2.0);
    v_base_coins := floor(v_minutes/15.0);
    v_milestones := array[10,30,60];
    update public.daily_activity set calm_minutes=calm_minutes+v_minutes
      where user_id=p_user_id and activity_date=v_date;
  end if;

  insert into public.reward_events(user_id,event_key,event_type,xp,coins)
  values(p_user_id,'session:'||p_session_id::text,v_session.session_type,v_base_xp,v_base_coins)
  on conflict(user_id,event_key) do nothing;

  foreach v_target in array v_milestones loop
    if v_after >= v_target then
      if v_session.session_type='focus' then
        v_milestone_xp := case v_target when 25 then 20 when 50 then 40 else 100 end;
        v_milestone_coins := case v_target when 25 then 10 when 50 then 20 else 50 end;
      else
        v_milestone_xp := case v_target when 10 then 10 when 30 then 25 else 50 end;
        v_milestone_coins := case v_target when 10 then 5 when 30 then 10 else 20 end;
      end if;
      insert into public.reward_events(user_id,event_key,event_type,xp,coins)
      values(p_user_id,v_session.session_type||':'||v_date::text||':milestone:'||v_target,
        v_session.session_type||'_milestone',v_milestone_xp,v_milestone_coins)
      on conflict(user_id,event_key) do nothing
      returning id into v_milestone_event;
      if v_milestone_event is not null then
        v_bonus_xp := v_bonus_xp+v_milestone_xp;
        v_bonus_coins := v_bonus_coins+v_milestone_coins;
        v_awarded_milestones := array_append(v_awarded_milestones,v_target);
      end if;
    end if;
  end loop;

  update public.profiles set
    total_xp=total_xp+v_base_xp+v_bonus_xp,
    total_coins=total_coins+v_base_coins+v_bonus_coins,
    focus_minutes_total=focus_minutes_total+case when v_session.session_type='focus' then v_minutes else 0 end,
    calm_minutes_total=calm_minutes_total+case when v_session.session_type='calm' then v_minutes else 0 end
  where id=p_user_id returning * into v_profile;

  update public.activity_sessions set status='completed',completed_at=now()
    where id=p_session_id and user_id=p_user_id;

  return jsonb_build_object(
    'ok',true,'applied',true,'sessionType',v_session.session_type,'minutes',v_minutes,
    'xpEarned',v_base_xp+v_bonus_xp,'coinsEarned',v_base_coins+v_bonus_coins,
    'milestones',coalesce((
      select jsonb_agg(jsonb_build_object('minutes',m,'xp',case when v_session.session_type='focus' then case m when 25 then 20 when 50 then 40 else 100 end else case m when 10 then 10 when 30 then 25 else 50 end end))
      from unnest(v_awarded_milestones) m
    ),'[]'::jsonb),
    'stats',jsonb_build_object('totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
      'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1)
  );
end;
$$;

create or replace function public.claim_solomon_checkin(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles%rowtype;
  v_date date := (now() at time zone 'Asia/Bangkok')::date;
  v_streak integer;
  v_xp integer;
  v_coins integer;
begin
  select * into v_profile from public.profiles where id=p_user_id for update;
  if not found then raise exception 'Profile not found'; end if;
  if v_profile.last_checkin_date=v_date then
    return jsonb_build_object('ok',true,'applied',false,'streak',v_profile.login_streak,
      'xpEarned',0,'coinsEarned',0,'stats',jsonb_build_object(
        'totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
        'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1,
        'loginStreak',v_profile.login_streak));
  end if;
  v_streak := case when v_profile.last_checkin_date=v_date-1 then v_profile.login_streak+1 else 1 end;
  v_xp := 20+least(v_streak-1,10)*2;
  v_coins := 10+least(v_streak-1,10);
  insert into public.daily_checkins(user_id,checkin_date,streak,xp,coins)
  values(p_user_id,v_date,v_streak,v_xp,v_coins)
  on conflict(user_id,checkin_date) do nothing;
  if not found then
    return jsonb_build_object('ok',true,'applied',false,'streak',v_profile.login_streak,'xpEarned',0,'coinsEarned',0);
  end if;
  insert into public.reward_events(user_id,event_key,event_type,xp,coins)
  values(p_user_id,'checkin:'||v_date::text,'daily_checkin',v_xp,v_coins)
  on conflict(user_id,event_key) do nothing;
  update public.profiles set
    total_xp=total_xp+v_xp,total_coins=total_coins+v_coins,
    last_checkin_date=v_date,login_streak=v_streak,
    best_login_streak=greatest(best_login_streak,v_streak)
  where id=p_user_id returning * into v_profile;
  return jsonb_build_object('ok',true,'applied',true,'streak',v_streak,'xpEarned',v_xp,'coinsEarned',v_coins,
    'stats',jsonb_build_object('totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
      'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1,
      'loginStreak',v_profile.login_streak));
end;
$$;

create or replace function public.claim_solomon_quest(p_user_id uuid,p_quest_key text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles%rowtype;
  v_activity public.daily_activity%rowtype;
  v_date date := (now() at time zone 'Asia/Bangkok')::date;
  v_progress integer := 0;
  v_target integer := 1;
  v_xp integer := 0;
  v_coins integer := 0;
  v_inserted uuid;
begin
  select * into v_profile from public.profiles where id=p_user_id for update;
  if not found then raise exception 'Profile not found'; end if;
  select * into v_activity from public.daily_activity
    where user_id=p_user_id and activity_date=v_date;

  case p_quest_key
    when 'focus_25' then v_progress:=coalesce(v_activity.focus_minutes,0);v_target:=25;v_xp:=20;v_coins:=10;
    when 'calm_10' then v_progress:=coalesce(v_activity.calm_minutes,0);v_target:=10;v_xp:=15;v_coins:=8;
    when 'quiz_5' then v_progress:=coalesce(v_activity.quiz_correct,0);v_target:=5;v_xp:=20;v_coins:=10;
    when 'game_1' then v_progress:=coalesce(v_activity.game_rounds_completed,0);v_target:=1;v_xp:=15;v_coins:=10;
    when 'mood_1' then v_progress:=coalesce(v_activity.mood_entries,0);v_target:=1;v_xp:=10;v_coins:=5;
    else return jsonb_build_object('ok',false,'error','ไม่พบภารกิจนี้');
  end case;

  if v_progress<v_target then
    return jsonb_build_object('ok',false,'error','ยังทำภารกิจไม่สำเร็จ','progress',v_progress,'target',v_target);
  end if;
  insert into public.daily_quest_claims(user_id,quest_date,quest_key,xp,coins)
  values(p_user_id,v_date,p_quest_key,v_xp,v_coins)
  on conflict(user_id,quest_date,quest_key) do nothing
  returning user_id into v_claimed;
  if v_claimed is null then
    select * into v_profile from public.profiles where id=p_user_id;
    return jsonb_build_object('ok',true,'applied',false,'xpEarned',0,'coinsEarned',0,
      'stats',jsonb_build_object('totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
        'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1));
  end if;

  insert into public.reward_events(user_id,event_key,event_type,xp,coins)
  values(p_user_id,'quest:'||v_date::text||':'||p_quest_key,'daily_quest',v_xp,v_coins)
  on conflict(user_id,event_key) do nothing;
  update public.profiles set total_xp=total_xp+v_xp,total_coins=total_coins+v_coins
  where id=p_user_id returning * into v_profile;
  return jsonb_build_object('ok',true,'applied',true,'quest',p_quest_key,
    'xpEarned',v_xp,'coinsEarned',v_coins,
    'stats',jsonb_build_object('totalXp',v_profile.total_xp,'totalCoins',v_profile.total_coins,
      'stars',v_profile.total_stars,'level',floor(sqrt(v_profile.total_xp::numeric/100))+1));
end;
$$;

create or replace function public.get_solomon_leaderboard(
  p_period text default 'weekly',
  p_user_id uuid default null
) returns jsonb
language sql
stable
security definer
set search_path = public
as $$
with weekly_xp as (
  select user_id,sum(xp)::bigint as points
  from public.reward_events
  where created_at >= now()-interval '7 days'
  group by user_id
), base as (
  select p.id,p.display_name,
    case when p_period='weekly' then coalesce(w.points,0) else p.total_xp end::bigint as points,
    p.total_xp,p.total_coins,p.total_stars,p.total_games,p.login_streak,
    (floor(sqrt(p.total_xp::numeric/100))+1)::integer as level
  from public.profiles p left join weekly_xp w on w.user_id=p.id
), ranked as (
  select b.*,row_number() over(order by points desc,display_name asc,id asc)::bigint as rank
  from base b where b.points>0
)
select jsonb_build_object(
  'period',case when p_period='weekly' then 'weekly' else 'alltime' end,
  'entries',coalesce((
    select jsonb_agg(jsonb_build_object(
      'rank',r.rank,'userId',r.id,'name',r.display_name,'points',r.points,
      'xp',r.total_xp,'coins',r.total_coins,'level',r.level,'stars',r.total_stars,
      'games',r.total_games,'loginStreak',r.login_streak,'isMe',r.id=p_user_id
    ) order by r.rank) from (select * from ranked order by rank limit 100) r
  ),'[]'::jsonb),
  'me',(select jsonb_build_object('rank',r.rank,'points',r.points,'xp',r.total_xp,
    'coins',r.total_coins,'level',r.level,'stars',r.total_stars,'games',r.total_games)
    from ranked r where r.id=p_user_id),
  'totalPlayers',(select count(*) from ranked),
  'updatedAt',now()
);
$$;

revoke all on function public.apply_solomon_reward(uuid,text,text,integer,integer,text,integer) from public,anon,authenticated;
revoke all on function public.complete_solomon_session(uuid,uuid) from public,anon,authenticated;
revoke all on function public.claim_solomon_checkin(uuid) from public,anon,authenticated;
revoke all on function public.claim_solomon_quest(uuid,text) from public,anon,authenticated;
revoke all on function public.get_solomon_leaderboard(text,uuid) from public,anon,authenticated;
grant execute on function public.apply_solomon_reward(uuid,text,text,integer,integer,text,integer) to service_role;
grant execute on function public.complete_solomon_session(uuid,uuid) to service_role;
grant execute on function public.claim_solomon_checkin(uuid) to service_role;
grant execute on function public.claim_solomon_quest(uuid,text) to service_role;
grant execute on function public.get_solomon_leaderboard(text,uuid) to service_role;
