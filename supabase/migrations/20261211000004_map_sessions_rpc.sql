-- Plan 3a: mapa de islas (get_map), sesiones por isla (build_lesson_session) y build_session
-- con isla de nuevas, fonética e isla de cada tarjeta.

-- Convierte una lista ordenada de conceptos en tarjetas. p_lesson_id: isla preferida para
-- informar lesson_id (si el concepto está en ella); si no, la isla de menor id del concepto.
create function public.render_session_cards(
  p_source text,
  p_target text,
  p_ids bigint[],
  p_kinds text[],
  p_lesson_id bigint default null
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
  lesson_id bigint
)
language sql
stable
security invoker
set search_path = ''
as $$
  select
    t.id,
    src.text,
    src.hint,
    acc.accepted,
    ex.source_text,
    ex.target_text,
    m.cefr,
    p_kinds[t.n],
    tgt.ipa,
    coalesce(
      (select lc.lesson_id from public.lesson_concepts lc
       where lc.lesson_id = p_lesson_id and lc.concept_id = t.id),
      (select min(lc.lesson_id) from public.lesson_concepts lc
       join public.lessons l on l.id = lc.lesson_id
       where lc.concept_id = t.id and l.lang = p_target)
    )
  from unnest(p_ids) with ordinality as t (id, n)
  join public.concept_lang_meta m on m.concept_id = t.id and m.lang = p_target
  join lateral (
    select l.text, l.hint from public.lexemes l
    where l.concept_id = t.id and l.lang = p_source and l.is_primary
  ) src on true
  join lateral (
    select array_agg(l.text order by l.is_primary desc, l.id) as accepted
    from public.lexemes l
    where l.concept_id = t.id and l.lang = p_target
  ) acc on true
  left join lateral (
    select l.ipa from public.lexemes l
    where l.concept_id = t.id and l.lang = p_target and l.is_primary
  ) tgt on true
  left join lateral (
    select xs.text as source_text, xt.text as target_text
    from public.examples xs
    join public.examples xt on xt.group_id = xs.group_id and xt.lang = p_target
    where xs.concept_id = t.id and xs.lang = p_source
    order by xs.id
    limit 1
  ) ex on true
  order by t.n;
$$;

revoke execute on function public.render_session_cards(text, text, bigint[], text[], bigint)
  from public, anon;
grant execute on function public.render_session_cards(text, text, bigint[], text[], bigint)
  to authenticated;

-- build_session: cambia su tabla de salida, así que se elimina y se recrea.
drop function public.build_session(text, text, int, text[], text[], text[], text);

create function public.build_session(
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
  lesson_id bigint
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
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
    select c.id, m.freq_rank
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
           row_number() over (order by lc.ord, e.freq_rank, e.id) as ord
    from eligible e
    left join public.lesson_concepts lc
      on lc.lesson_id = p_new_lesson_id and lc.concept_id = e.id
    where not exists (select 1 from states s where s.concept_id = e.id)
      and (p_new_lesson_id is null or lc.lesson_id is not null)
    order by lc.ord, e.freq_rank, e.id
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

revoke execute on function public.build_session(text, text, int, text[], text[], text[], text, bigint)
  from public, anon;
grant execute on function public.build_session(text, text, int, text[], text[], text[], text, bigint)
  to authenticated;

-- Sesión de una isla: sus vencidas (por fecha) y después sus no vistas (en su orden).
create function public.build_lesson_session(
  p_source text,
  p_target text,
  p_lesson_id bigint,
  p_activity text default 'flashcard'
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
  lesson_id bigint
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_ids bigint[];
  v_kinds text[];
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;

  with items as (
    select lc.concept_id, lc.ord, s.due, s.concept_id is not null as seen
    from public.lesson_concepts lc
    left join public.card_states s
      on s.concept_id = lc.concept_id
     and s.user_id = v_uid
     and s.source_lang = p_source
     and s.target_lang = p_target
     and s.activity = p_activity
    where lc.lesson_id = p_lesson_id
      and exists (
        select 1 from public.lexemes l
        where l.concept_id = lc.concept_id and l.lang = p_source and l.is_primary
      )
  ),
  picked as (
    select i.concept_id, 1 as grp, i.due, i.ord from items i where i.seen and i.due <= now()
    union all
    select i.concept_id, 2, null, i.ord from items i where not i.seen
  )
  select
    array_agg(p.concept_id order by p.grp, p.due, p.ord),
    array_agg(case p.grp when 1 then 'due' else 'new' end order by p.grp, p.due, p.ord)
  into v_ids, v_kinds
  from picked p;

  return query
  select * from public.render_session_cards(
    p_source, p_target, coalesce(v_ids, '{}'), coalesce(v_kinds, '{}'), p_lesson_id
  );
end;
$$;

revoke execute on function public.build_lesson_session(text, text, bigint, text) from public, anon;
grant execute on function public.build_lesson_session(text, text, bigint, text) to authenticated;

-- Mapa del usuario: una fila por isla, en orden de mar (nivel), tema (sort_order) e isla.
create function public.get_map(p_source text, p_target text)
returns table (
  lesson_id bigint,
  cefr text,
  topic_slug text,
  topic_name text,
  topic_icon text,
  topic_order int,
  lesson_ord int,
  total int,
  seen int,
  learned int,
  mastered int,
  due int,
  is_next boolean,
  is_last_practiced boolean
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_start text;
  v_last bigint;
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;

  select coalesce((
    select uc.start_level from public.user_courses uc
    where uc.user_id = v_uid and uc.source_lang = p_source and uc.target_lang = p_target
  ), 'A1') into v_start;

  select s.lesson_id into v_last
  from public.practice_sessions s
  where s.user_id = v_uid and s.kind = 'lesson' and s.lesson_id is not null
    and s.source_lang = p_source and s.target_lang = p_target
  order by s.started_at desc
  limit 1;

  return query
  with stats as (
    select
      l.id,
      l.cefr,
      t.slug,
      coalesce(tn.name, t.slug) as name,
      t.icon,
      t.sort_order,
      t.id as topic_id,
      l.ord,
      count(*)::int as total,
      count(s.concept_id)::int as seen,
      (count(*) filter (where s.phase = 'review'))::int as learned,
      (count(*) filter (where s.phase = 'review' and s.stability >= 21))::int as mastered,
      (count(*) filter (where s.due <= now()))::int as due
    from public.lessons l
    join public.topics t on t.id = l.topic_id
    left join public.topic_names tn on tn.topic_id = t.id and tn.lang = p_source
    join public.lesson_concepts lc on lc.lesson_id = l.id
    left join public.card_states s
      on s.concept_id = lc.concept_id
     and s.user_id = v_uid
     and s.source_lang = p_source
     and s.target_lang = p_target
     and s.activity = 'flashcard'
    where l.lang = p_target
    group by l.id, l.cefr, t.slug, tn.name, t.icon, t.sort_order, t.id, l.ord
  ),
  next_one as (
    select st.id from stats st
    where st.seen < st.total and st.cefr >= v_start
    order by st.cefr, st.sort_order, st.topic_id, st.ord
    limit 1
  )
  select
    st.id, st.cefr, st.slug, st.name, st.icon, st.sort_order, st.ord,
    st.total, st.seen, st.learned, st.mastered, st.due,
    st.id = (select n.id from next_one n) is true,
    st.id = v_last is true
  from stats st
  order by st.cefr, st.sort_order, st.topic_id, st.ord;
end;
$$;

revoke execute on function public.get_map(text, text) from public, anon;
grant execute on function public.get_map(text, text) to authenticated;
