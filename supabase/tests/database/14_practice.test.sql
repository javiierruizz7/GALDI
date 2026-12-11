begin;
select plan(16);

select tests.create_user('a1400000-0000-0000-0000-000000000001');
select tests.create_user('b1400000-0000-0000-0000-000000000002');

-- Una palabra con dos temas (no debe salir dos veces).
insert into public.concepts (id, pos) overriding system value values (941401, 'phrase');
insert into public.lexemes (concept_id, lang, text, is_primary)
values (941401, 'es', 'pan comido', true), (941401, 'en', 'piece of cake', true);
insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank) values (941401, 'en', 'B1', 9999);
insert into public.concept_topics (concept_id, topic_id)
select 941401, id from public.topics where slug in ('food', 'home');

select tests.as_user('a1400000-0000-0000-0000-000000000001');

-- 1. Filtros a partir de los datos
select results_eq(
  $$select words from public.practice_filters('es', 'en') where kind = 'level' and value = 'A1'$$,
  array[67], 'nivel A1 con su número de palabras'
);
select results_eq(
  $$select words from public.practice_filters('es', 'en') where kind = 'topic' and value = 'home'$$,
  array[13], 'tema Casa con su número (incluye la expresión)'
);
select ok(
  exists (select 1 from public.practice_filters('es', 'en') where kind = 'pos' and value = 'phrase' and words = 1),
  'tipo «phrase» aparece porque hay una'
);
select ok(
  not exists (select 1 from public.practice_filters('es', 'en') where kind = 'pos' and value = 'pronoun'),
  'tipos sin palabras no aparecen'
);
select ok(
  (select label from public.practice_filters('es', 'en') where kind = 'topic' and value = 'home') is not null,
  'cada tema lleva su nombre'
);

-- 2. Sesión de práctica
select results_eq(
  $$select count(*)::int from public.build_practice('es', 'en', 20)$$,
  array[20], 'General: 20 tarjetas'
);
select results_eq(
  $$select count(distinct concept_id)::int from public.build_practice('es', 'en', 200)$$,
  $$select count(*)::int from public.build_practice('es', 'en', 200)$$,
  'sin repetidas aunque una palabra tenga dos temas'
);
select results_eq(
  $$select count(*)::int from public.build_practice('es', 'en', 200)$$,
  array[133], 'General con N mayor que el vocabulario: todas las que hay'
);
select ok(
  (select bool_and(cefr = 'A2') from public.build_practice('es', 'en', 10, p_levels => array['A2'])),
  'filtro por nivel'
);
select results_eq(
  $$select count(*)::int from public.build_practice('es', 'en', 50, p_topics => array['clothes'])$$,
  array[10], 'filtro por tema'
);
select results_eq(
  $$select kind from public.build_practice('es', 'en', 50, p_pos => array['phrase'])$$,
  array['new'], 'una palabra nunca vista es «new»'
);

-- 3. Diccionario
select results_eq(
  $$select answer from public.search_vocabulary('es', 'en', 'el bebe')$$,
  array['baby'], 'busca sin tildes'
);
select results_eq(
  $$select prompt from public.search_vocabulary('es', 'en', 'PIECE of')$$,
  array['pan comido'], 'busca en inglés y sin mayúsculas'
);
select tests.as_postgres();
insert into public.card_states (user_id, concept_id, source_lang, target_lang, activity,
  stability, difficulty, due, phase, reps, lapses, last_review)
values ('a1400000-0000-0000-0000-000000000001', 941401, 'es', 'en', 'flashcard',
  30, 5, now() + interval '30 days', 'review', 5, 0, now());
select tests.as_user('a1400000-0000-0000-0000-000000000001');
select results_eq(
  $$select status, total::int from public.search_vocabulary('es', 'en', 'pan comido')$$,
  $$values ('mastered', 1)$$, 'estado propio y total'
);
select tests.as_user('b1400000-0000-0000-0000-000000000002');
select results_eq(
  $$select status from public.search_vocabulary('es', 'en', 'pan comido')$$,
  array['new'], 'B no ve el estado de A'
);

-- 4. Tipo de sesión
select lives_ok(
  $$select public.start_session('5e140000-0000-0000-0000-000000000001', 'es', 'en', 'practice')$$,
  'sesión de tipo practice'
);

select * from finish();
rollback;
