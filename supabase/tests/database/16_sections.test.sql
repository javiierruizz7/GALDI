begin;
select plan(13);

insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');
insert into public.topics (id, slug, sort_order) overriding system value
values (9601, 't_s1', 2), (9602, 't_s2', 1);
insert into public.topic_names (topic_id, lang, name) values (9601, 'xa', 'Comida');

create function pg_temp.add(p_id bigint, p_topic bigint, p_cefr text, p_pos text, p_rank int)
returns void language plpgsql as $$
begin
  insert into public.concepts (id, pos) overriding system value values (p_id, p_pos);
  insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank) values (p_id, 'xb', p_cefr, p_rank);
  insert into public.concept_topics (concept_id, topic_id) values (p_id, p_topic);
  insert into public.lexemes (concept_id, lang, text, is_primary)
  values (p_id, 'xa', 'es' || p_id, true), (p_id, 'xb', 'en' || p_id, true);
end;
$$;
select pg_temp.add(960201, 9602, 'A1', 'noun', 1);
select pg_temp.add(960202, 9602, 'A1', 'verb', 2);
select pg_temp.add(960101, 9601, 'A1', 'noun', 3);
select pg_temp.add(960111, 9601, 'B1', 'noun', 4);
select pg_temp.add(960112, 9601, 'B1', 'verb', 5);
-- Una palabra con dos temas: cuenta en ambos, pero una vez en el nivel.
insert into public.concept_topics (concept_id, topic_id) values (960101, 9602);

select tests.create_user('a1600000-0000-0000-0000-000000000001');
select tests.create_user('b1600000-0000-0000-0000-000000000002');
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, stability)
values
  ('a1600000-0000-0000-0000-000000000001', 960201, 'xa', 'xb', now() + interval '20 days', 'review', 21),
  ('a1600000-0000-0000-0000-000000000001', 960202, 'xa', 'xb', now() - interval '1 day', 'review', 20.9),
  ('a1600000-0000-0000-0000-000000000001', 960101, 'xa', 'xb', now() - interval '1 day', 'learning', 1);

select tests.as_user('a1600000-0000-0000-0000-000000000001');
select results_eq(
  $$select cefr, value, label, total from public.get_sections('xa', 'xb') where kind = 'topic'$$,
  $$values ('A1'::text, 't_s2'::text, 't_s2'::text, 3), ('A1', 't_s1', 'Comida', 1), ('B1', 't_s1', 'Comida', 2)$$,
  'secciones por nivel y tema, en el orden de los temas y con su nombre'
);
select results_eq(
  $$select total, seen, learned, mastered, due from public.get_sections('xa', 'xb')
    where kind = 'topic' and value = 't_s2'$$,
  $$values (3, 3, 2, 1, 2)$$,
  'progreso de la sección'
);
select results_eq(
  $$select cefr, value, total, seen from public.get_sections('xa', 'xb') where kind = 'level'$$,
  $$values ('A1'::text, 'A1'::text, 3, 3), ('B1', 'B1', 2, 0)$$,
  'el nivel cuenta una vez cada palabra'
);
select results_eq(
  $$select cefr, value, total from public.get_sections('xa', 'xb') where kind = 'pos'$$,
  $$values ('A1'::text, 'noun'::text, 2), ('A1', 'verb', 1), ('B1', 'noun', 1), ('B1', 'verb', 1)$$,
  'secciones por tipo de palabra'
);

select tests.as_user('b1600000-0000-0000-0000-000000000002');
select is(
  (select sum(seen)::int from public.get_sections('xa', 'xb')), 0,
  'el progreso de otro usuario no se ve'
);

-- Repaso del día: las nuevas empiezan en el nivel de partida y luego el resto.
select results_eq(
  $$select concept_id from public.build_session('xa', 'xb', 3)$$,
  $$values (960201::bigint), (960202), (960101)$$,
  'sin nivel de partida, nuevas desde A1'
);
reset role;
insert into public.user_courses (user_id, source_lang, target_lang, start_level)
values ('b1600000-0000-0000-0000-000000000002', 'xa', 'xb', 'B1');
select tests.as_user('b1600000-0000-0000-0000-000000000002');
select results_eq(
  $$select concept_id from public.build_session('xa', 'xb', 3)$$,
  $$values (960111::bigint), (960112), (960201)$$,
  'con partida en B1, primero las nuevas de B1'
);
select results_eq(
  $$select concept_id from public.build_session('xa', 'xb', 2, p_levels => array['A1'])$$,
  $$values (960201::bigint), (960202)$$,
  'los filtros de nivel siguen mandando'
);

-- Logros sin islas: «first_city» son 20 palabras dominadas.
reset role;
select tests.create_user('c1600000-0000-0000-0000-000000000003');
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, stability)
select 'c1600000-0000-0000-0000-000000000003', x.concept_id, 'es', 'en', now() + interval '30 days', 'review', 30
from (select m.concept_id from public.concept_lang_meta m where m.lang = 'en' order by m.concept_id limit 19) x;
select ok(
  not exists (select 1 from public.award_achievements('c1600000-0000-0000-0000-000000000003', 0) c where c = 'first_city'),
  '19 dominadas no bastan'
);
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, stability)
select 'c1600000-0000-0000-0000-000000000003', x.concept_id, 'es', 'en', now() + interval '30 days', 'review', 30
from (select m.concept_id from public.concept_lang_meta m where m.lang = 'en' order by m.concept_id offset 19 limit 1) x;
select ok(
  exists (select 1 from public.award_achievements('c1600000-0000-0000-0000-000000000003', 0) c where c = 'first_city'),
  'con 20 dominadas, el logro'
);

select ok(
  not has_function_privilege('anon', 'public.get_sections(text, text)', 'execute'),
  'anon no puede pedir secciones'
);
select ok(
  has_function_privilege('authenticated', 'public.get_sections(text, text)', 'execute'),
  'un usuario sí'
);
select set_config('request.jwt.claims', '', true);
select throws_ok(
  $$select * from public.get_sections('xa', 'xb')$$, '42501', null, 'sin sesión, error'
);
select * from finish();
rollback;
