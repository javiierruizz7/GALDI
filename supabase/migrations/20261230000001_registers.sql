-- Registro (formal, informal o neutro) de cada respuesta. De momento solo lo
-- llevan las conjunciones; en las demás palabras es null.
-- Las funciones que devuelven tarjetas cambian su tabla de salida (columna nueva
-- al final), así que se eliminan y se recrean; lo demás sigue igual.

alter table public.lexemes
  add column register text check (register in ('formal', 'informal', 'neutral'));

drop function public.render_session_cards(text, text, bigint[], text[], bigint);
drop function public.build_session(text, text, int, text[], text[], text[], text, bigint);
drop function public.build_lesson_session(text, text, bigint, text);
drop function public.build_practice(text, text, int, text[], text[], text[]);
drop function public.search_vocabulary(text, text, text, text[], text[], text[], int, int);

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
  lesson_id bigint,
  registers text[]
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
    ),
    acc.registers
  from unnest(p_ids) with ordinality as t (id, n)
  join public.concept_lang_meta m on m.concept_id = t.id and m.lang = p_target
  join lateral (
    select l.text, l.hint from public.lexemes l
    where l.concept_id = t.id and l.lang = p_source and l.is_primary
  ) src on true
  join lateral (
    select array_agg(l.text order by l.is_primary desc, l.id) as accepted,
           case when count(l.register) > 0
             then array_agg(l.register order by l.is_primary desc, l.id)
           end as registers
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
  lesson_id bigint,
  registers text[]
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
  total bigint,
  register text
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
         count(*) over (),
         (select l.register from public.lexemes l
          where l.concept_id = e.id and l.lang = p_target
          order by l.is_primary desc, l.id limit 1)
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

revoke execute on function public.render_session_cards(text, text, bigint[], text[], bigint) from public, anon;
grant execute on function public.render_session_cards(text, text, bigint[], text[], bigint) to authenticated;
revoke execute on function public.build_session(text, text, int, text[], text[], text[], text, bigint) from public, anon;
grant execute on function public.build_session(text, text, int, text[], text[], text[], text, bigint) to authenticated;
revoke execute on function public.build_lesson_session(text, text, bigint, text) from public, anon;
grant execute on function public.build_lesson_session(text, text, bigint, text) to authenticated;
revoke execute on function public.build_practice(text, text, int, text[], text[], text[]) from public, anon;
grant execute on function public.build_practice(text, text, int, text[], text[], text[]) to authenticated;
revoke execute on function public.search_vocabulary(text, text, text, text[], text[], text[], int, int) from public, anon;
grant execute on function public.search_vocabulary(text, text, text, text[], text[], text[], int, int) to authenticated;

-- Cada palabra admite «registers»: el registro de la respuesta principal y de las
-- alternativas, en ese orden. Conserva los permisos (solo el administrador).
create or replace function public.import_content(p_source text, p_target text, p_data jsonb)
returns int
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  w record;
  v_id bigint;
  v_topic bigint;
  v_group uuid;
  v_created int := 0;
begin
  insert into public.topics (slug, sort_order, icon)
  select t.slug, t.sort, t.slug
  from jsonb_to_recordset(p_data -> 'topics') as t (slug text, sort int)
  on conflict (slug) do update set sort_order = excluded.sort_order;

  insert into public.topic_names (topic_id, lang, name)
  select tp.id, n.lang, n.name
  from jsonb_to_recordset(p_data -> 'topics') as t (slug text, source text, target text)
  join public.topics tp on tp.slug = t.slug
  cross join lateral (values (p_source, t.source), (p_target, t.target)) as n (lang, name)
  on conflict (topic_id, lang) do update set name = excluded.name;

  for w in
    select * from jsonb_to_recordset(p_data -> 'words') as x (
      key text, topic text, cefr text, pos text, rank int, source text, hint text,
      target text, ipa text, alts text[], registers text[],
      example_source text, example_target text
    )
  loop
    select c.id into v_id from public.concepts c where c.key = w.key;
    if v_id is null then
      -- Adopta la palabra de muestra equivalente, si la hay.
      select c.id into v_id
      from public.concepts c
      join public.lexemes s
        on s.concept_id = c.id and s.lang = p_source and s.is_primary and s.text = w.source
      join public.lexemes t
        on t.concept_id = c.id and t.lang = p_target and t.is_primary and t.text = w.target
      where c.key is null and c.pos = w.pos
      order by c.id
      limit 1;
      if v_id is null then
        insert into public.concepts (pos, key) values (w.pos, w.key) returning id into v_id;
        v_created := v_created + 1;
      end if;
    end if;
    update public.concepts set key = w.key, pos = w.pos where id = v_id;

    insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank)
    values (v_id, p_target, w.cefr, w.rank)
    on conflict (concept_id, lang)
      do update set cefr = excluded.cefr, freq_rank = excluded.freq_rank;

    select t.id into strict v_topic from public.topics t where t.slug = w.topic;
    delete from public.concept_topics where concept_id = v_id and topic_id <> v_topic;
    insert into public.concept_topics (concept_id, topic_id)
    values (v_id, v_topic) on conflict do nothing;
    -- Si ha cambiado de tema o nivel, sale de su isla antigua.
    delete from public.lesson_concepts lc
    using public.lessons l
    where lc.concept_id = v_id and l.id = lc.lesson_id and l.lang = p_target
      and (l.topic_id <> v_topic or l.cefr <> w.cefr);

    delete from public.lexemes where concept_id = v_id and lang in (p_source, p_target);
    insert into public.lexemes (concept_id, lang, text, is_primary, hint, ipa, register)
    values (v_id, p_source, w.source, true, w.hint, null, null),
           (v_id, p_target, w.target, true, null, w.ipa, w.registers[1]);
    insert into public.lexemes (concept_id, lang, text, is_primary, register)
    select v_id, p_target, a.text, false, w.registers[a.n + 1]
    from unnest(w.alts) with ordinality as a (text, n)
    order by a.n;

    delete from public.examples where concept_id = v_id and lang in (p_source, p_target);
    if w.example_source is not null then
      v_group := gen_random_uuid();
      insert into public.examples (concept_id, lang, text, group_id)
      values (v_id, p_source, w.example_source, v_group),
             (v_id, p_target, w.example_target, v_group);
    end if;
  end loop;

  -- Tras cargar miles de palabras, sin estadísticas al día el reparto en islas es lentísimo.
  analyze public.concepts, public.concept_lang_meta, public.concept_topics, public.lexemes,
    public.lessons, public.lesson_concepts;

  delete from public.lessons l
  where l.lang = p_target
    and not exists (select 1 from public.lesson_concepts lc where lc.lesson_id = l.id);
  perform public.generate_lessons(p_target);
  return v_created;
end;
$$;
