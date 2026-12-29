begin;
select plan(21);

insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');
insert into public.topics (id, slug) overriding system value
values (9201, 't_lx1'), (9202, 't_lx2'), (9203, 't_lx3'), (9204, 't_lx4'), (9205, 't_lx5');

-- Crea conceptos [p_from, p_to] (freq_rank = i) en un tema y nivel; id = p_base + i.
create function pg_temp.add_concepts(p_topic bigint, p_cefr text, p_base bigint, p_from int, p_to int)
returns void language plpgsql as $$
begin
  insert into public.concepts (id, pos) overriding system value
  select p_base + i, 'noun' from generate_series(p_from, p_to) i;
  insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank)
  select p_base + i, 'xb', p_cefr, i from generate_series(p_from, p_to) i;
  insert into public.concept_topics (concept_id, topic_id)
  select p_base + i, p_topic from generate_series(p_from, p_to) i;
end;
$$;

-- Tamaños de las islas de un tema, por orden.
create function pg_temp.sizes(p_topic bigint)
returns int[] language sql as $$
  select coalesce(array_agg(n order by ord), '{}') from (
    select l.ord, count(*)::int n
    from public.lessons l join public.lesson_concepts lc on lc.lesson_id = l.id
    where l.topic_id = p_topic and l.lang = 'xb'
    group by l.ord
  ) s;
$$;

select has_table('public', 'lessons', 'existe lessons');
select has_table('public', 'lesson_concepts', 'existe lesson_concepts');
select has_column('public', 'topics', 'sort_order', 'existe topics.sort_order');
select has_column('public', 'topics', 'icon', 'existe topics.icon');
select has_column('public', 'lexemes', 'ipa', 'existe lexemes.ipa');

-- 45 palabras -> 20 + 25 (el resto de 5 se une a la anterior)
select pg_temp.add_concepts(9201, 'A1', 920100, 1, 45);
select is(public.generate_lessons('xb'), 2, '45 palabras: 2 islas creadas');
select is(pg_temp.sizes(9201), array[20, 25], '45 palabras: islas de 20 y 25');
select results_eq(
  $$select array_agg(lc.concept_id - 920100 order by lc.ord)
    from public.lessons l join public.lesson_concepts lc on lc.lesson_id = l.id
    where l.topic_id = 9201 and l.ord = 1$$,
  $$select array_agg(i::bigint order by i) from generate_series(1, 20) i$$,
  'la isla 1 tiene las 20 más frecuentes, en orden'
);
select is(public.generate_lessons('xb'), 0, 'sin cambios: 0 islas nuevas');
select is(pg_temp.sizes(9201), array[20, 25], 'sin cambios: mismas islas');

-- 50 palabras -> 20, 20, 10; luego +3 -> se añaden a la última; luego +25 -> isla nueva de 25
select pg_temp.add_concepts(9202, 'A1', 920200, 1, 50);
select public.generate_lessons('xb');
select is(pg_temp.sizes(9202), array[20, 20, 10], '50 palabras: 20, 20, 10');
select pg_temp.add_concepts(9202, 'A1', 920200, 51, 53);
select is(public.generate_lessons('xb'), 0, '+3 palabras: ninguna isla nueva');
select is(pg_temp.sizes(9202), array[20, 20, 13], '+3 palabras: van al final de la última isla');
select pg_temp.add_concepts(9202, 'A1', 920200, 54, 78);
select is(public.generate_lessons('xb'), 1, '+25 palabras: una isla nueva');
select is(pg_temp.sizes(9202), array[20, 20, 13, 25], '+25 palabras: las islas existentes no cambian');

-- Tema pequeño
select pg_temp.add_concepts(9203, 'A1', 920300, 1, 5);
select public.generate_lessons('xb');
select is(pg_temp.sizes(9203), array[5], 'tema de 5 palabras: una isla de 5');

-- Un concepto en dos temas aparece en una isla de cada tema
insert into public.concept_topics (concept_id, topic_id) values (920301, 9204);
select public.generate_lessons('xb');
select is(
  (select count(distinct l.topic_id)::int from public.lesson_concepts lc
   join public.lessons l on l.id = lc.lesson_id where lc.concept_id = 920301),
  2, 'concepto en dos temas: está en una isla de cada uno'
);

-- Mismo tema en dos niveles -> islas separadas
select pg_temp.add_concepts(9205, 'A1', 920500, 1, 10);
select pg_temp.add_concepts(9205, 'A2', 920500, 11, 20);
select public.generate_lessons('xb');
select results_eq(
  $$select cefr, count(*)::int from public.lessons where topic_id = 9205 group by cefr order by cefr$$,
  $$values ('A1'::text, 1), ('A2'::text, 1)$$,
  'un tema en dos niveles: una isla por nivel'
);

-- Permisos
select tests.as_user('c7c7c7c7-0000-0000-0000-000000000007');
select ok((select count(*) from public.lessons where lang = 'xb') > 0, 'authenticated lee las islas');
select throws_ok(
  $$insert into public.lessons (topic_id, lang, cefr, ord) values (9201, 'xb', 'A1', 99)$$,
  '42501', null, 'authenticated no puede crear islas'
);
select throws_ok($$select public.generate_lessons('xb')$$, '42501', null,
  'authenticated no puede ejecutar generate_lessons');

select * from finish();
rollback;
