-- Pestaña «Practicar»: filtros a partir de los datos, sesión de práctica libre
-- sobre todo el vocabulario y diccionario con buscador.

alter table public.practice_sessions
  drop constraint practice_sessions_kind_check,
  add constraint practice_sessions_kind_check
    check (kind in ('lesson', 'review', 'custom', 'retry', 'practice'));

-- Texto para comparar sin mayúsculas ni tildes.
create function public.fold(p text)
returns text
language sql
immutable
set search_path = ''
as $$
  select translate(lower(p), 'áàäâéèëêíìïîóòöôúùüûñç', 'aaaaeeeeiiiioooouuuunc');
$$;

-- Palabras que se pueden practicar (con palabra en ambos idiomas) y filtradas.
create function public.practice_eligible(
  p_source text,
  p_target text,
  p_levels text[] default null,
  p_topics text[] default null,
  p_pos text[] default null
)
returns table (id bigint, cefr text, pos text, freq_rank int)
language sql
stable
security invoker
set search_path = ''
as $$
  select c.id, m.cefr, c.pos, m.freq_rank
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
    );
$$;

-- 1. Filtros disponibles con su número de palabras.
create function public.practice_filters(p_source text, p_target text)
returns table (kind text, value text, label text, words int)
language sql
stable
security invoker
set search_path = ''
as $$
  with e as (select * from public.practice_eligible(p_source, p_target))
  select 'level', e.cefr, e.cefr, count(*)::int from e group by e.cefr
  union all
  select 'topic', t.slug, coalesce(n.name, t.slug), count(distinct e.id)::int
  from e
  join public.concept_topics ct on ct.concept_id = e.id
  join public.topics t on t.id = ct.topic_id
  left join public.topic_names n on n.topic_id = t.id and n.lang = p_source
  group by t.slug, n.name
  union all
  select 'pos', e.pos, e.pos, count(*)::int from e group by e.pos
  order by 1, 2;
$$;

-- 2. Sesión de práctica: hasta 30 % vencidas, 20 % más falladas, 30 % nuevas
--    al azar y el resto cualquiera del filtro al azar; barajada.
create function public.build_practice(
  p_source text,
  p_target text,
  p_count int,
  p_levels text[] default null,
  p_topics text[] default null,
  p_pos text[] default null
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
volatile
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
    select e.id from public.practice_eligible(p_source, p_target, p_levels, p_topics, p_pos) e
  ),
  states as (
    select s.concept_id, s.due, s.lapses, s.last_rating
    from public.card_states s
    where s.user_id = v_uid and s.source_lang = p_source
      and s.target_lang = p_target and s.activity = 'flashcard'
  ),
  due as (
    select e.id, 'due' as k
    from eligible e join states s on s.concept_id = e.id
    where s.due <= now()
    order by s.due
    limit ceil(0.3 * p_count)::int
  ),
  leech as (
    select e.id, 'leech' as k
    from eligible e join states s on s.concept_id = e.id
    where s.due > now() and (s.last_rating = 1 or s.lapses >= 3)
    order by s.lapses desc, random()
    limit ceil(0.2 * p_count)::int
  ),
  fresh as (
    select e.id, 'new' as k
    from eligible e
    where not exists (select 1 from states s where s.concept_id = e.id)
    order by random()
    limit ceil(0.3 * p_count)::int
  ),
  first_pick as (
    select * from due union all select * from leech union all select * from fresh
  ),
  rest as (
    select e.id,
           case when exists (select 1 from states s where s.concept_id = e.id)
                then 'seen' else 'new' end as k
    from eligible e
    where not exists (select 1 from first_pick f where f.id = e.id)
    order by random()
    limit greatest(p_count - (select count(*) from first_pick), 0)
  ),
  picked as (
    select * from (select * from first_pick limit p_count) f
    union all select * from rest
  ),
  shuffled as (select p.id, p.k, random() as r from picked p)
  select array_agg(s.id order by s.r), array_agg(s.k order by s.r)
  into v_ids, v_kinds
  from shuffled s;

  return query
  select * from public.render_session_cards(
    p_source, p_target, coalesce(v_ids, '{}'), coalesce(v_kinds, '{}'), null
  );
end;
$$;

-- 3. Diccionario: busca en ambos idiomas sin mayúsculas ni tildes; estado
--    propio de cada palabra; paginado.
create function public.search_vocabulary(
  p_source text,
  p_target text,
  p_query text default null,
  p_levels text[] default null,
  p_topics text[] default null,
  p_pos text[] default null,
  p_limit int default 30,
  p_offset int default 0
)
returns table (
  concept_id bigint,
  prompt text,
  answer text,
  cefr text,
  pos text,
  ipa text,
  example_source text,
  example_target text,
  status text,
  total bigint
)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_q text := nullif(public.fold(trim(coalesce(p_query, ''))), '');
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  return query
  with e as (
    select x.id, x.cefr, x.pos, x.freq_rank
    from public.practice_eligible(p_source, p_target, p_levels, p_topics, p_pos) x
    where v_q is null or exists (
      select 1 from public.lexemes l
      where l.concept_id = x.id and l.lang in (p_source, p_target)
        and public.fold(l.text) like '%' || v_q || '%'
    )
  )
  select e.id,
         (select l.text from public.lexemes l
          where l.concept_id = e.id and l.lang = p_source and l.is_primary),
         (select l.text from public.lexemes l
          where l.concept_id = e.id and l.lang = p_target
          order by l.is_primary desc, l.id limit 1),
         e.cefr,
         e.pos,
         (select l.ipa from public.lexemes l
          where l.concept_id = e.id and l.lang = p_target
          order by l.is_primary desc, l.id limit 1),
         xs.text,
         xt.text,
         case
           when s.concept_id is null then 'new'
           when s.phase = 'review' and s.stability >= 21 then 'mastered'
           when s.phase = 'review' then 'learned'
           else 'learning'
         end,
         count(*) over ()
  from e
  left join public.card_states s
    on s.user_id = v_uid and s.concept_id = e.id and s.source_lang = p_source
   and s.target_lang = p_target and s.activity = 'flashcard'
  left join lateral (
    select x.text, x.group_id from public.examples x
    where x.concept_id = e.id and x.lang = p_target order by x.id limit 1
  ) xt on true
  left join public.examples xs on xs.group_id = xt.group_id and xs.lang = p_source
  order by public.fold((select l.text from public.lexemes l
            where l.concept_id = e.id and l.lang = p_source and l.is_primary)), e.id
  limit least(greatest(coalesce(p_limit, 30), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

revoke execute on function public.practice_eligible(text, text, text[], text[], text[]) from public, anon;
grant execute on function public.practice_eligible(text, text, text[], text[], text[]) to authenticated;
revoke execute on function public.practice_filters(text, text) from public, anon;
grant execute on function public.practice_filters(text, text) to authenticated;
revoke execute on function public.build_practice(text, text, int, text[], text[], text[]) from public, anon;
grant execute on function public.build_practice(text, text, int, text[], text[], text[]) to authenticated;
revoke execute on function public.search_vocabulary(text, text, text, text[], text[], text[], int, int)
  from public, anon;
grant execute on function public.search_vocabulary(text, text, text, text[], text[], text[], int, int)
  to authenticated;
