-- La app deja el mapa de islas: secciones por nivel y tema (o tipo de palabra),
-- repaso del día sin isla de destino y logros que no dependen de islas.

-- 1. Secciones con su progreso. kind = 'level' (total del nivel), 'topic' o 'pos'.
create function public.get_sections(p_source text, p_target text)
returns table (
  cefr text,
  kind text,
  value text,
  label text,
  total int,
  seen int,
  learned int,
  mastered int,
  due int
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;

  return query
  with words as (
    select e.id, e.cefr, e.pos,
           s.concept_id is not null as seen,
           coalesce(s.phase = 'review', false) as learned,
           coalesce(s.phase = 'review' and s.stability >= 21, false) as mastered,
           coalesce(s.due <= now(), false) as due
    from public.practice_eligible(p_source, p_target) e
    left join public.card_states s
      on s.concept_id = e.id
     and s.user_id = v_uid
     and s.source_lang = p_source
     and s.target_lang = p_target
     and s.activity = 'flashcard'
  ),
  grouped as (
    select w.*, 'level' as k, w.cefr as v, w.cefr as name, 0 as grp, 0 as ord from words w
    union all
    select w.*, 'topic', t.slug, coalesce(tn.name, t.slug), 1, t.sort_order
    from words w
    join public.concept_topics ct on ct.concept_id = w.id
    join public.topics t on t.id = ct.topic_id
    left join public.topic_names tn on tn.topic_id = t.id and tn.lang = p_source
    union all
    select w.*, 'pos', w.pos, w.pos, 2, 0 from words w
  )
  select g.cefr, g.k, g.v, g.name,
         count(*)::int,
         (count(*) filter (where g.seen))::int,
         (count(*) filter (where g.learned))::int,
         (count(*) filter (where g.mastered))::int,
         (count(*) filter (where g.due))::int
  from grouped g
  group by g.cefr, g.grp, g.ord, g.k, g.v, g.name
  order by g.cefr, g.grp, g.ord, g.v;
end;
$$;
revoke execute on function public.get_sections(text, text) from public, anon;
grant execute on function public.get_sections(text, text) to authenticated;

-- 2. Repaso del día: las palabras nuevas empiezan en el nivel de partida.
create or replace function public.build_session(
  p_source text,
  p_target text,
  p_count int,
  p_levels text[] default null,
  p_topics text[] default null,
  p_pos text[] default null,
  p_activity text default 'flashcard',
  p_new_lesson_id bigint default null
)
returns table (
  concept_id bigint,
  prompt text,
  hint text,
  accepted text[],
  example_source text,
  example_target text,
  cefr text,
  kind text,
  ipa text,
  lesson_id bigint,
  registers text[]
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  -- Sin isla ni filtro de nivel, las nuevas empiezan en el nivel de partida.
  v_start text := case
    when p_new_lesson_id is null and coalesce(cardinality(p_levels), 0) = 0 then coalesce((
      select uc.start_level from public.user_courses uc
      where uc.user_id = auth.uid() and uc.source_lang = p_source and uc.target_lang = p_target
    ), 'A1')
    else 'A1'
  end;
  v_ids bigint[];
  v_kinds text[];
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  if p_count is null or p_count < 1 or p_count > 200 then
    raise exception 'p_count debe estar entre 1 y 200' using errcode = '22023';
  end if;

  with eligible as (
    select c.id, m.cefr, m.freq_rank
    from public.concepts c
    join public.concept_lang_meta m on m.concept_id = c.id and m.lang = p_target
    where (p_levels is null or cardinality(p_levels) = 0 or m.cefr = any (p_levels))
      and (p_pos is null or cardinality(p_pos) = 0 or c.pos = any (p_pos))
      and (p_topics is null or cardinality(p_topics) = 0 or exists (
        select 1
        from public.concept_topics ct
        join public.topics t on t.id = ct.topic_id
        where ct.concept_id = c.id and t.slug = any (p_topics)
      ))
      and exists (
        select 1 from public.lexemes l
        where l.concept_id = c.id and l.lang = p_source and l.is_primary
      )
      and exists (
        select 1 from public.lexemes l
        where l.concept_id = c.id and l.lang = p_target
      )
  ),
  states as (
    select s.concept_id, s.due, s.lapses, s.last_rating
    from public.card_states s
    where s.user_id = v_uid
      and s.source_lang = p_source
      and s.target_lang = p_target
      and s.activity = p_activity
  ),
  due as (
    select e.id, 1 as grp,
           row_number() over (order by s.due, e.freq_rank, e.id) as ord
    from eligible e
    join states s on s.concept_id = e.id
    where s.due <= now()
    order by s.due, e.freq_rank, e.id
    limit p_count
  ),
  leech as (
    select e.id, 2 as grp,
           row_number() over (order by s.lapses desc, s.due, e.id) as ord
    from eligible e
    join states s on s.concept_id = e.id
    where s.due > now()
      and (s.last_rating = 1 or (s.lapses >= 3 and s.last_rating <= 2))
    order by s.lapses desc, s.due, e.id
    limit least(ceil(0.2 * p_count)::int, p_count - (select count(*) from due))
  ),
  fresh as (
    select e.id, 3 as grp,
           row_number() over (order by lc.ord, e.cefr < v_start, e.freq_rank, e.id) as ord
    from eligible e
    left join public.lesson_concepts lc
      on lc.lesson_id = p_new_lesson_id and lc.concept_id = e.id
    where not exists (select 1 from states s where s.concept_id = e.id)
      and (p_new_lesson_id is null or lc.lesson_id is not null)
    order by lc.ord, e.cefr < v_start, e.freq_rank, e.id
    limit p_count - (select count(*) from due) - (select count(*) from leech)
  ),
  picked as (
    select * from due
    union all select * from leech
    union all select * from fresh
  )
  select
    array_agg(p.id order by p.grp, p.ord),
    array_agg(case p.grp when 1 then 'due' when 2 then 'leech' else 'new' end order by p.grp, p.ord)
  into v_ids, v_kinds
  from picked p;

  return query
  select * from public.render_session_cards(
    p_source, p_target, coalesce(v_ids, '{}'), coalesce(v_kinds, '{}'), p_new_lesson_id
  );
end;
$$;

-- 3. Logros: «first_city» pasa a ser 20 palabras dominadas (antes, una isla entera).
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
  v_mastered int;
  v_candidates text[] := '{}';
begin
  select count(*)::int, (count(*) filter (where s.stability >= 21))::int
  into v_learned, v_mastered
  from public.card_states s
  where s.user_id = p_uid and s.phase = 'review';

  v_candidates := v_candidates
    || case when v_streak >= 3 then array['streak_3'] else '{}' end
    || case when v_streak >= 7 then array['streak_7'] else '{}' end
    || case when v_streak >= 30 then array['streak_30'] else '{}' end
    || case when v_streak >= 100 then array['streak_100'] else '{}' end
    || case when v_mastered >= 20 then array['first_city'] else '{}' end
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
    || case when exists (select 1 from archipelagos) then array['archipelago_done'] else '{}' end
  into v_candidates;

  return query
  insert into public.user_achievements (user_id, code)
  select p_uid, c from unnest(v_candidates) as c
  on conflict do nothing
  returning code;
end;
$$;
