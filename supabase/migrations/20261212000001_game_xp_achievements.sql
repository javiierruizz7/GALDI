-- Plan 3b: XP de cada sesión, logros (pasaporte) y datos del jugador.

-- 1. XP, mejor combo y modo de la sesión (los calcula el cliente; aquí se acotan).
alter table public.practice_sessions
  add column xp int not null default 0 check (xp >= 0),
  add column best_combo int not null default 0 check (best_combo >= 0),
  add column mode text check (mode in ('text', 'voice'));

-- 2. Logros conseguidos. Solo los concede el servidor.
create table public.user_achievements (
  user_id uuid not null references auth.users (id) on delete cascade,
  code text not null check (code ~ '^[A-Za-z0-9_]+$'),
  earned_at timestamptz not null default now(),
  primary key (user_id, code)
);
alter table public.user_achievements enable row level security;
create policy user_achievements_select_own on public.user_achievements
  for select to authenticated using (user_id = (select auth.uid()));
grant select on public.user_achievements to authenticated;

-- 3. Racha de un usuario concreto (misma regla que get_streak, sin auth.uid()).
create function public.streak_of(p_uid uuid)
returns int
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_tz text;
  v_today date;
  v_start date;
  v_streak int;
begin
  select p.tz into v_tz from public.profiles p where p.user_id = p_uid;
  if not found then
    return 0;
  end if;
  v_today := (now() at time zone v_tz)::date;
  v_start := case
    when exists (
      select 1 from public.practice_sessions s
      where s.user_id = p_uid and s.finished_at is not null
        and (s.finished_at at time zone v_tz)::date = v_today
    ) then v_today
    else v_today - 1
  end;
  with days as (
    select distinct (s.finished_at at time zone v_tz)::date as day
    from public.practice_sessions s
    where s.user_id = p_uid and s.finished_at is not null
      and (s.finished_at at time zone v_tz)::date <= v_start
  )
  select count(*)::int into v_streak
  from (
    select d.day, row_number() over (order by d.day desc) - 1 as pos
    from days d
  ) x
  where (v_start - x.day) = x.pos;
  return v_streak;
end;
$$;
revoke execute on function public.streak_of(uuid) from public, anon, authenticated;

-- 4. Concede los logros cuyo criterio se cumple y devuelve solo los nuevos.
create function public.award_achievements(p_uid uuid, p_best_combo int)
returns setof text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_streak int := public.streak_of(p_uid);
  v_learned int;
  v_candidates text[] := '{}';
begin
  select count(*)::int into v_learned
  from public.card_states s
  where s.user_id = p_uid and s.phase = 'review';

  v_candidates := v_candidates
    || case when v_streak >= 3 then array['streak_3'] else '{}' end
    || case when v_streak >= 7 then array['streak_7'] else '{}' end
    || case when v_streak >= 30 then array['streak_30'] else '{}' end
    || case when v_streak >= 100 then array['streak_100'] else '{}' end
    || case when v_learned >= 50 then array['learned_50'] else '{}' end
    || case when v_learned >= 250 then array['learned_250'] else '{}' end
    || case when v_learned >= 1000 then array['learned_1000'] else '{}' end
    || case when p_best_combo >= 10 then array['combo_10'] else '{}' end
    || case when p_best_combo >= 25 then array['combo_25'] else '{}' end
    || case when exists (
         select 1 from public.practice_sessions s
         where s.user_id = p_uid and s.finished_at is not null and s.mode = 'voice'
       ) then array['first_voice'] else '{}' end;

  -- Estado de cada palabra de cada isla para este usuario.
  with words as (
    select l.id as lesson_id, l.topic_id, l.lang, l.cefr, lc.concept_id,
           exists (
             select 1 from public.card_states s
             where s.user_id = p_uid and s.concept_id = lc.concept_id
               and s.target_lang = l.lang and s.phase = 'review'
           ) as learned,
           exists (
             select 1 from public.card_states s
             where s.user_id = p_uid and s.concept_id = lc.concept_id
               and s.target_lang = l.lang and s.phase = 'review' and s.stability >= 21
           ) as mastered
    from public.lessons l
    join public.lesson_concepts lc on lc.lesson_id = l.id
  ),
  seas as (
    select 'sea_' || w.cefr as code
    from words w
    where w.cefr in ('A1', 'A2', 'B1', 'B2', 'C1')
    group by w.lang, w.cefr
    having bool_and(w.learned)
  ),
  cities as (
    select w.lesson_id, w.topic_id, w.lang, w.cefr
    from words w
    group by w.lesson_id, w.topic_id, w.lang, w.cefr
    having bool_and(w.mastered)
  ),
  archipelagos as (
    select 1
    from public.lessons l
    left join cities c on c.lesson_id = l.id
    group by l.topic_id, l.lang, l.cefr
    having bool_and(c.lesson_id is not null)
  )
  select v_candidates
    || coalesce((select array_agg(distinct s.code) from seas s), '{}')
    || case when exists (select 1 from cities) then array['first_city'] else '{}' end
    || case when exists (select 1 from archipelagos) then array['archipelago_done'] else '{}' end
  into v_candidates;

  return query
  insert into public.user_achievements (user_id, code)
  select p_uid, c from unnest(v_candidates) as c
  on conflict do nothing
  returning code;
end;
$$;
revoke execute on function public.award_achievements(uuid, int) from public, anon, authenticated;

-- 5. finish_session con XP, combo y modo; devuelve los logros nuevos.
--    Los parámetros nuevos llevan valor por defecto: las llamadas de 5 siguen valiendo.
drop function public.finish_session(uuid, int, int, int, int);

create function public.finish_session(
  p_id uuid,
  p_cards int,
  p_first_try_correct int,
  p_recovered int,
  p_failed int,
  p_xp int default 0,
  p_best_combo int default 0,
  p_mode text default null
)
returns table (code text)
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  if not exists (select 1 from public.practice_sessions s where s.id = p_id and s.user_id = v_uid) then
    raise exception 'sesión no encontrada' using errcode = 'P0002';
  end if;
  update public.practice_sessions
  set finished_at = now(),
      cards = p_cards,
      first_try_correct = p_first_try_correct,
      recovered = p_recovered,
      failed = p_failed,
      xp = least(greatest(coalesce(p_xp, 0), 0), greatest(coalesce(p_cards, 0), 0) * 45),
      best_combo = greatest(coalesce(p_best_combo, 0), 0),
      mode = p_mode
  where id = p_id and user_id = v_uid and finished_at is null;
  -- Ya estaba terminada: nada nuevo.
  if not found then
    return;
  end if;
  return query select a from public.award_achievements(v_uid, coalesce(p_best_combo, 0)) a;
end;
$$;
revoke execute on function public.finish_session(uuid, int, int, int, int, int, int, text)
  from public, anon;
grant execute on function public.finish_session(uuid, int, int, int, int, int, int, text)
  to authenticated;

-- 6. Datos del jugador actual: XP total, XP de la semana (lunes–domingo en
--    Europe/Madrid) y logros.
create function public.week_start(p_at timestamptz default now())
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select date_trunc('week', p_at at time zone 'Europe/Madrid') at time zone 'Europe/Madrid';
$$;

create function public.get_player()
returns table (xp_total int, xp_week int, achievements text[])
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  return query
  select
    coalesce((select sum(s.xp)::int from public.practice_sessions s
              where s.user_id = v_uid and s.finished_at is not null), 0),
    coalesce((select sum(s.xp)::int from public.practice_sessions s
              where s.user_id = v_uid and s.finished_at >= public.week_start()), 0),
    coalesce((select array_agg(a.code order by a.earned_at, a.code)
              from public.user_achievements a where a.user_id = v_uid), '{}');
end;
$$;
revoke execute on function public.get_player() from public, anon;
grant execute on function public.get_player() to authenticated;
