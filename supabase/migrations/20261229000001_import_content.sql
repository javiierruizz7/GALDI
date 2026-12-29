-- Plan 2: carga del vocabulario real. Cada palabra tiene una clave estable, así
-- que cargar otra vez corrige sin duplicar ni perder el progreso.

alter table public.concepts add column key text unique check (key ~ '^[a-z0-9_.-]+$');

-- p_data: {"topics": [{slug, sort, source, target}],
--          "words": [{key, topic, cefr, pos, rank, source, hint, target, ipa, alts,
--                     example_source, example_target}]}
-- Devuelve cuántas palabras ha creado. No borra las que falten en p_data.
create function public.import_content(p_source text, p_target text, p_data jsonb)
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
      target text, ipa text, alts text[], example_source text, example_target text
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
    insert into public.lexemes (concept_id, lang, text, is_primary, hint, ipa)
    values (v_id, p_source, w.source, true, w.hint, null),
           (v_id, p_target, w.target, true, null, w.ipa);
    insert into public.lexemes (concept_id, lang, text, is_primary)
    select v_id, p_target, a, false from unnest(w.alts) a;

    delete from public.examples where concept_id = v_id and lang in (p_source, p_target);
    if w.example_source is not null then
      v_group := gen_random_uuid();
      insert into public.examples (concept_id, lang, text, group_id)
      values (v_id, p_source, w.example_source, v_group),
             (v_id, p_target, w.example_target, v_group);
    end if;
  end loop;

  delete from public.lessons l
  where l.lang = p_target
    and not exists (select 1 from public.lesson_concepts lc where lc.lesson_id = l.id);
  perform public.generate_lessons(p_target);
  return v_created;
end;
$$;

revoke execute on function public.import_content(text, text, jsonb) from public, anon, authenticated;
