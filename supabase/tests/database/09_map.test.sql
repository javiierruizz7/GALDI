begin;
select plan(17);

insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');
insert into public.topics (id, slug, sort_order) overriding system value
values (9301, 't_m1', 2), (9302, 't_m2', 1);
insert into public.topic_names (topic_id, lang, name) values (9301, 'xa', 'Comida');

-- Conceptos con lexemas xa (primario) y xb (primario con ipa)
create function pg_temp.add(p_id bigint, p_topic bigint, p_cefr text, p_rank int)
returns void language plpgsql as $$
begin
  insert into public.concepts (id, pos) overriding system value values (p_id, 'noun');
  insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank) values (p_id, 'xb', p_cefr, p_rank);
  insert into public.concept_topics (concept_id, topic_id) values (p_id, p_topic);
  insert into public.lexemes (concept_id, lang, text, is_primary) values (p_id, 'xa', 'es' || p_id, true);
  insert into public.lexemes (concept_id, lang, text, is_primary, ipa)
  values (p_id, 'xb', 'en' || p_id, true, '/en' || p_id || '/');
end;
$$;
select pg_temp.add(930201, 9302, 'A1', 1);
select pg_temp.add(930202, 9302, 'A1', 2);
select pg_temp.add(930203, 9302, 'A1', 3);
select pg_temp.add(930101, 9301, 'A1', 4);
select pg_temp.add(930102, 9301, 'A1', 5);
select pg_temp.add(930111, 9301, 'A2', 6);
select pg_temp.add(930112, 9301, 'A2', 7);
select public.generate_lessons('xb');

create function pg_temp.lesson(p_topic bigint, p_cefr text) returns bigint language sql as $$
  select id from public.lessons where topic_id = p_topic and cefr = p_cefr and lang = 'xb' and ord = 1;
$$;
create function pg_temp.state(p_user uuid, p_concept bigint, p_phase text, p_stab float8, p_due timestamptz)
returns void language sql as $$
  insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, stability)
  values (p_user, p_concept, 'xa', 'xb', p_due, p_phase, p_stab);
$$;

select tests.create_user('a9a9a9a9-0000-0000-0000-000000000001');
select tests.create_user('b9b9b9b9-0000-0000-0000-000000000002');
select tests.create_user('c9c9c9c9-0000-0000-0000-000000000003');

-- A: isla t_m2/A1 vista entera; 2 aprendidas (1 dominada), 2 vencidas
select pg_temp.state('a9a9a9a9-0000-0000-0000-000000000001', 930201, 'review', 21, now() + interval '20 days');
select pg_temp.state('a9a9a9a9-0000-0000-0000-000000000001', 930202, 'review', 20.9, now() - interval '1 day');
select pg_temp.state('a9a9a9a9-0000-0000-0000-000000000001', 930203, 'learning', 1, now() - interval '2 days');
-- B: todo visto y nada vencido
select pg_temp.state('b9b9b9b9-0000-0000-0000-000000000002', c, 'review', 5, now() + interval '5 days')
from unnest(array[930201, 930202, 930203, 930101, 930102, 930111, 930112]::bigint[]) c;

select has_function('public', 'get_map', array['text', 'text'], 'existe get_map');
select has_function('public', 'build_lesson_session', array['text', 'text', 'bigint', 'text'],
  'existe build_lesson_session');

select tests.as_user('a9a9a9a9-0000-0000-0000-000000000001');
select results_eq(
  $$select topic_slug, cefr, topic_name from public.get_map('xa', 'xb')$$,
  $$values ('t_m2'::text, 'A1'::text, 't_m2'::text), ('t_m1', 'A1', 'Comida'), ('t_m1', 'A2', 'Comida')$$,
  'orden por nivel y sort_order; nombre en el idioma base o el slug'
);
select results_eq(
  $$select total, seen, learned, mastered, due from public.get_map('xa', 'xb') where topic_slug = 't_m2'$$,
  $$values (3, 3, 2, 1, 2)$$,
  'contadores: vistas, aprendidas, dominadas (stability >= 21) y vencidas'
);
select results_eq(
  $$select topic_slug, cefr from public.get_map('xa', 'xb') where is_next$$,
  $$values ('t_m1'::text, 'A1'::text)$$,
  'siguiente destino: la primera isla no vista entera'
);
select tests.as_postgres();
insert into public.user_courses (user_id, source_lang, target_lang, start_level)
values ('a9a9a9a9-0000-0000-0000-000000000001', 'xa', 'xb', 'A2');
select tests.as_user('a9a9a9a9-0000-0000-0000-000000000001');
select results_eq(
  $$select topic_slug, cefr from public.get_map('xa', 'xb') where is_next$$,
  $$values ('t_m1'::text, 'A2'::text)$$,
  'siguiente destino: empieza en el mar del nivel de inicio'
);
select results_eq(
  $$select concept_id, kind from public.build_lesson_session('xa', 'xb', pg_temp.lesson(9302, 'A1'))$$,
  $$values (930203::bigint, 'due'::text), (930202, 'due')$$,
  'sesión de isla: vencidas por fecha; excluye vistas no vencidas'
);
select results_eq(
  $$select concept_id, kind from public.build_lesson_session('xa', 'xb', pg_temp.lesson(9301, 'A1'))$$,
  $$values (930101::bigint, 'new'::text), (930102, 'new')$$,
  'sesión de isla: nuevas en su orden'
);

-- Última isla practicada
select tests.as_postgres();
insert into public.practice_sessions (id, user_id, source_lang, target_lang, kind, lesson_id, started_at)
values
  (gen_random_uuid(), 'a9a9a9a9-0000-0000-0000-000000000001', 'xa', 'xb', 'lesson',
   pg_temp.lesson(9301, 'A1'), now() - interval '2 days'),
  (gen_random_uuid(), 'a9a9a9a9-0000-0000-0000-000000000001', 'xa', 'xb', 'lesson',
   pg_temp.lesson(9302, 'A1'), now() - interval '1 day'),
  (gen_random_uuid(), 'a9a9a9a9-0000-0000-0000-000000000001', 'xa', 'xb', 'review',
   null, now());
select tests.as_user('a9a9a9a9-0000-0000-0000-000000000001');
select results_eq(
  $$select topic_slug from public.get_map('xa', 'xb') where is_last_practiced$$,
  array['t_m2'::text],
  'última isla practicada: la de la sesión de isla más reciente'
);

-- B: todo visto
select tests.as_user('b9b9b9b9-0000-0000-0000-000000000002');
select results_eq(
  $$select count(*)::int from public.get_map('xa', 'xb') where is_next$$,
  array[0], 'todo visto: no hay siguiente destino'
);
select is_empty(
  $$select * from public.build_lesson_session('xa', 'xb', pg_temp.lesson(9302, 'A1'))$$,
  'isla sin nada que practicar: sesión vacía'
);

-- C: nada visto
select tests.as_user('c9c9c9c9-0000-0000-0000-000000000003');
select results_eq(
  $$select topic_slug, cefr from public.get_map('xa', 'xb') where is_next$$,
  $$values ('t_m2'::text, 'A1'::text)$$,
  'sin curso ni progreso: siguiente destino = primera isla de A1'
);
select results_eq(
  $$select seen, learned from public.get_map('xa', 'xb') where topic_slug = 't_m2'$$,
  $$values (0, 0)$$,
  'cada usuario ve solo su progreso'
);
select results_eq(
  $$select count(*)::int from public.get_map('xa', 'xb') where is_last_practiced$$,
  array[0], 'sin sesiones de isla: ninguna última practicada'
);
select results_eq(
  $$select concept_id from public.build_session('xa', 'xb', 10, p_new_lesson_id => pg_temp.lesson(9301, 'A2'))$$,
  $$values (930111::bigint), (930112)$$,
  'build_session con isla: las nuevas salen solo de esa isla'
);
select results_eq(
  $$select ipa, lesson_id from public.build_session('xa', 'xb', 1, p_new_lesson_id => pg_temp.lesson(9301, 'A2'))$$,
  $$select '/en930111/'::text, pg_temp.lesson(9301, 'A2')$$,
  'build_session devuelve ipa e isla'
);
select results_eq(
  $$select lesson_id from public.build_session('xa', 'xb', 1)$$,
  $$select pg_temp.lesson(9302, 'A1')$$,
  'sin isla indicada: lesson_id es la isla del concepto'
);

select * from finish();
rollback;
