-- Plan 3b: ranking semanal, ocultarse, desbloqueos validados en servidor
-- y sellos de oro.

-- 1. Perfil: ocultarse del ranking y colores especiales.
alter table public.profiles
  add column hide_from_ranking boolean not null default false,
  drop constraint profiles_vehicle_color_known,
  add constraint profiles_vehicle_color_known check (
    vehicle_color in ('orange', 'teal', 'pink', 'violet', 'yellow', 'navy', 'gold', 'night')
  );

-- 2. Nivel de jugador: XP para el nivel n = round(100 · (n − 1)^1.73), máx. 99.
create function public.level_for_xp(p_xp int)
returns int
language sql
immutable
set search_path = ''
as $$
  select coalesce(max(n), 1)
  from generate_series(1, 99) n
  where round(100 * power(n - 1, 1.73)) <= p_xp;
$$;

-- 3. Desbloqueos (mismas reglas que lib/features/game/domain/unlocks.dart).
create function public.vehicle_allowed(p_uid uuid, p_vehicle text, p_color text)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_level int;
  v_earned text[];
begin
  select public.level_for_xp(coalesce(sum(s.xp), 0)::int) into v_level
  from public.practice_sessions s
  where s.user_id = p_uid and s.finished_at is not null;
  select coalesce(array_agg(a.code), '{}') into v_earned
  from public.user_achievements a where a.user_id = p_uid;
  return (p_vehicle <> 'submarine' or 'streak_7' = any (v_earned))
     and (p_vehicle <> 'train' or v_level >= 10)
     and (p_color <> 'gold' or v_level >= 5)
     and (p_color <> 'night' or 'streak_30' = any (v_earned));
end;
$$;
revoke execute on function public.vehicle_allowed(uuid, text, text) from public, anon, authenticated;

create function public.check_vehicle_unlocked()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (new.vehicle is distinct from old.vehicle or new.vehicle_color is distinct from old.vehicle_color)
     and not public.vehicle_allowed(new.user_id, new.vehicle, new.vehicle_color) then
    raise exception 'vehículo o color bloqueado' using errcode = '42501';
  end if;
  return new;
end;
$$;
create trigger profiles_vehicle_unlocked
  before update of vehicle, vehicle_color on public.profiles
  for each row execute function public.check_vehicle_unlocked();

-- 4. XP por usuario y semana (lunes en Europe/Madrid), con la hora de su
--    última sesión de esa semana para desempatar.
create function public.weekly_xp()
returns table (user_id uuid, week date, xp int, last_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select s.user_id,
         date_trunc('week', s.finished_at at time zone 'Europe/Madrid')::date,
         sum(s.xp)::int,
         max(s.finished_at)
  from public.practice_sessions s
  join public.profiles p on p.user_id = s.user_id and p.nickname is not null
  where s.finished_at is not null
  group by 1, 2
  having sum(s.xp) > 0;
$$;
revoke execute on function public.weekly_xp() from public, anon, authenticated;

-- 5. Ranking de una semana (por defecto, la actual). Solo @nick, vehículo y XP.
--    Quien se oculta solo se ve a sí mismo.
create function public.get_weekly_ranking(p_week_start date default null)
returns table (
  rank int, nickname text, vehicle text, vehicle_color text,
  xp int, is_me boolean, hidden boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_week date := coalesce(
    p_week_start,
    (public.week_start() at time zone 'Europe/Madrid')::date
  );
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  return query
  select (row_number() over (order by w.xp desc, w.last_at, p.nickname))::int,
         p.nickname, p.vehicle, p.vehicle_color, w.xp,
         p.user_id = v_uid, p.hide_from_ranking
  from public.weekly_xp() w
  join public.profiles p on p.user_id = w.user_id
  where w.week = date_trunc('week', v_week)::date
    and (not p.hide_from_ranking or p.user_id = v_uid)
  order by 1;
end;
$$;
revoke execute on function public.get_weekly_ranking(date) from public, anon;
grant execute on function public.get_weekly_ranking(date) to authenticated;

-- 6. Logros: añade «ranking_winner» (1.º de una semana ya terminada,
--    contando a los ocultos). El resto, igual que en la migración anterior.
create or replace function public.award_achievements(p_uid uuid, p_best_combo int)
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
       ) then array['first_voice'] else '{}' end
    || case when exists (
         select 1
         from (
           select w.user_id,
                  row_number() over (partition by w.week order by w.xp desc, w.last_at) as pos
           from public.weekly_xp() w
           where w.week < (public.week_start() at time zone 'Europe/Madrid')::date
         ) r
         where r.user_id = p_uid and r.pos = 1
       ) then array['ranking_winner'] else '{}' end;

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

-- 7. Sellos de oro: palabras propias dominadas (fase review, stability ≥ 21).
create function public.get_gold_stamps()
returns table (concept_id bigint, prompt text, answer text, cefr text, mastered_at timestamptz)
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
  select s.concept_id,
         (select x.text from public.lexemes x
          where x.concept_id = s.concept_id and x.lang = s.source_lang and x.is_primary),
         (select x.text from public.lexemes x
          where x.concept_id = s.concept_id and x.lang = s.target_lang and x.is_primary),
         m.cefr,
         s.last_review
  from public.card_states s
  left join public.concept_lang_meta m on m.concept_id = s.concept_id and m.lang = s.target_lang
  where s.user_id = v_uid and s.phase = 'review' and s.stability >= 21
  order by s.last_review desc nulls last, s.concept_id;
end;
$$;
revoke execute on function public.get_gold_stamps() from public, anon;
grant execute on function public.get_gold_stamps() to authenticated;
