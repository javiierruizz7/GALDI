-- Elige las tarjetas de una sesión para el usuario actual.
-- Prioridad: 1) vencidas (más atrasadas primero)
--            2) muy falladas no vencidas (last_rating = Again o lapses >= 3), hasta ceil(20 % de N)
--            3) nuevas no vistas por frecuencia, hasta completar N
-- Los filtros (nivel, tópico, tipo de palabra) se aplican a los tres grupos.
-- Solo entran conceptos con palabra primaria en p_source y al menos una en p_target.
-- Las filas salen en orden de prioridad; el barajado lo hace la app.

create function public.build_session(
  p_source text,
  p_target text,
  p_count int,
  p_levels text[] default null,
  p_topics text[] default null,
  p_pos text[] default null,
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
  kind text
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
  if p_count is null or p_count < 1 or p_count > 200 then
    raise exception 'p_count debe estar entre 1 y 200' using errcode = '22023';
  end if;

  return query
  with eligible as (
    select c.id, m.cefr, m.freq_rank
    from public.concepts c
    join public.concept_lang_meta m on m.concept_id = c.id and m.lang = p_target
    where (p_levels is null or m.cefr = any (p_levels))
      and (p_pos is null or c.pos = any (p_pos))
      and (p_topics is null or exists (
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
      and (s.last_rating = 1 or s.lapses >= 3)
    order by s.lapses desc, s.due, e.id
    limit least(ceil(0.2 * p_count)::int, p_count - (select count(*) from due))
  ),
  fresh as (
    select e.id, 3 as grp,
           row_number() over (order by e.freq_rank, e.id) as ord
    from eligible e
    where not exists (select 1 from states s where s.concept_id = e.id)
    order by e.freq_rank, e.id
    limit p_count - (select count(*) from due) - (select count(*) from leech)
  ),
  picked as (
    select * from due
    union all select * from leech
    union all select * from fresh
  )
  select
    p.id,
    src.text,
    src.hint,
    acc.accepted,
    ex.source_text,
    ex.target_text,
    e.cefr,
    case p.grp when 1 then 'due' when 2 then 'leech' else 'new' end
  from picked p
  join eligible e on e.id = p.id
  join lateral (
    select l.text, l.hint
    from public.lexemes l
    where l.concept_id = p.id and l.lang = p_source and l.is_primary
  ) src on true
  join lateral (
    select array_agg(l.text order by l.is_primary desc, l.id) as accepted
    from public.lexemes l
    where l.concept_id = p.id and l.lang = p_target
  ) acc on true
  left join lateral (
    select xs.text as source_text, xt.text as target_text
    from public.examples xs
    join public.examples xt on xt.group_id = xs.group_id and xt.lang = p_target
    where xs.concept_id = p.id and xs.lang = p_source
    order by xs.id
    limit 1
  ) ex on true
  order by p.grp, p.ord;
end;
$$;

revoke execute on function public.build_session(text, text, int, text[], text[], text[], text)
  from public, anon;
grant execute on function public.build_session(text, text, int, text[], text[], text[], text)
  to authenticated;
