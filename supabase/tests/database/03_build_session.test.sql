begin;
select plan(26);

-- ---------------------------------------------------------------------------
-- Fixture aislado: idiomas ficticios xa (base) -> xb (a aprender), para no
-- depender del vocabulario real y probar que nada asume es/en.
--   Conceptos 910001..910030: rank = i; A1 (1-12), A2 (13-22), B1 (23-30)
--   pos: i%3=0 -> verb, resto noun; tópico: i%3=1 food, 2 animals, 0 travel
--   910031: sin lexema en xa; 910032: sin lexema en xb (ambos A1, rank 1)
-- ---------------------------------------------------------------------------
insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');
insert into public.topics (id, slug) overriding system value
values (9101, 't_food'), (9102, 't_animals'), (9103, 't_travel');

insert into public.concepts (id, pos) overriding system value
select 910000 + i, case when i % 3 = 0 then 'verb' else 'noun' end
from generate_series(1, 32) as i;

insert into public.lexemes (concept_id, lang, text, is_primary)
select 910000 + i, 'xa', 'xa_' || i, true from generate_series(1, 30) as i;
insert into public.lexemes (concept_id, lang, text, is_primary)
select 910000 + i, 'xb', 'xb_' || i, true from generate_series(1, 30) as i;
insert into public.lexemes (concept_id, lang, text, is_primary)
values (910001, 'xb', 'xb_1_alt', false),
       (910031, 'xb', 'xb_31', true),
       (910032, 'xa', 'xa_32', true);
update public.lexemes set hint = 'pista_1' where concept_id = 910001 and lang = 'xa';

insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank)
select 910000 + i, 'xb',
       case when i <= 12 then 'A1' when i <= 22 then 'A2' else 'B1' end,
       i
from generate_series(1, 30) as i;
insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank)
values (910031, 'xb', 'A1', 1), (910032, 'xb', 'A1', 1);

insert into public.concept_topics (concept_id, topic_id)
select 910000 + i, case i % 3 when 1 then 9101 when 2 then 9102 else 9103 end
from generate_series(1, 32) as i;

insert into public.examples (concept_id, lang, text, group_id)
values (910001, 'xa', 'ejemplo xa', '11111111-1111-1111-1111-111111111111'),
       (910001, 'xb', 'example xb', '11111111-1111-1111-1111-111111111111');

select tests.create_user('cccccccc-0000-0000-0000-000000000003');

-- ---------------------------------------------------------------------------
-- Sin progreso: solo nuevas, por frecuencia, respetando el nivel
-- ---------------------------------------------------------------------------
select tests.as_user('cccccccc-0000-0000-0000-000000000003');

select results_eq(
  $$select concept_id from public.build_session('xa', 'xb', 5, array['A1']) $$,
  $$values (910001::bigint), (910002), (910003), (910004), (910005)$$,
  'sin progreso: 5 nuevas de A1 por freq_rank ascendente'
);
select results_eq(
  $$select distinct kind from public.build_session('xa', 'xb', 5, array['A1'])$$,
  $$values ('new'::text)$$,
  'sin progreso: todas son new'
);
select results_eq(
  $$select prompt, hint, accepted, example_source, example_target, cefr
    from public.build_session('xa', 'xb', 1)$$,
  $$values ('xa_1'::text, 'pista_1'::text, array['xb_1', 'xb_1_alt'], 'ejemplo xa'::text, 'example xb'::text, 'A1'::text)$$,
  'devuelve pregunta, pista, respuestas aceptadas (primaria primero), ejemplo y nivel'
);
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 100)
    where concept_id in (910031, 910032)$$,
  array[0],
  'los conceptos sin palabra en un idioma no aparecen nunca'
);
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 100)$$,
  array[30],
  'con N mayor que el vocabulario devuelve solo lo que hay'
);

-- Filtros
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 20, null, array['t_food'])
    where concept_id not in (select concept_id from public.concept_topics where topic_id = 9101)$$,
  array[0],
  'filtro de tópico: todas las filas son del tópico'
);
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 20, null, array['t_food'])$$,
  array[10],
  'filtro de tópico: devuelve todas las del tópico (10)'
);
select results_eq(
  $$select concept_id from public.build_session('xa', 'xb', 20, array['B1'], null, array['verb'])$$,
  $$values (910024::bigint), (910027), (910030)$$,
  'filtros que dejan 3 conceptos con N=20 devuelven esos 3'
);

-- ---------------------------------------------------------------------------
-- Con progreso: vencidas -> falladas -> nuevas
-- (los estados se preparan como postgres; en la app los escribe record_review)
-- ---------------------------------------------------------------------------
select tests.as_postgres();
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, last_rating, lapses)
values
  ('cccccccc-0000-0000-0000-000000000003', 910010, 'xa', 'xb', now() - interval '2 days', 'review', 3, 0),
  ('cccccccc-0000-0000-0000-000000000003', 910011, 'xa', 'xb', now() - interval '1 day',  'review', 3, 0),
  ('cccccccc-0000-0000-0000-000000000003', 910012, 'xa', 'xb', now() + interval '5 days', 'relearning', 1, 1),
  ('cccccccc-0000-0000-0000-000000000003', 910013, 'xa', 'xb', now() + interval '9 days', 'review', 3, 0);
select tests.as_user('cccccccc-0000-0000-0000-000000000003');

select results_eq(
  $$select kind from public.build_session('xa', 'xb', 10)$$,
  $$values ('due'::text), ('due'), ('leech'), ('new'), ('new'), ('new'), ('new'), ('new'), ('new'), ('new')$$,
  '2 vencidas + 1 fallada + N=10: due, due, leech y 7 new'
);
select results_eq(
  $$select concept_id from public.build_session('xa', 'xb', 3)$$,
  $$values (910010::bigint), (910011), (910012)$$,
  'la vencida más atrasada va primero; luego la fallada'
);
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 30) where concept_id = 910013$$,
  array[0],
  'una tarjeta vista, no vencida y sin fallos no aparece'
);
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 30)
    where kind = 'new' and concept_id in (910010, 910011, 910012, 910013)$$,
  array[0],
  'las tarjetas ya vistas nunca salen como new'
);

-- Filtros aplicados también a vencidas
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 10, array['B1'])
    where kind = 'due'$$,
  array[0],
  'el filtro de nivel también se aplica a las vencidas (910010/910011 son A1)'
);

-- 12 vencidas y N=10: solo vencidas
select tests.as_postgres();
delete from public.card_states where user_id = 'cccccccc-0000-0000-0000-000000000003';
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, last_rating)
select 'cccccccc-0000-0000-0000-000000000003'::uuid, 910000 + i, 'xa', 'xb',
       now() - make_interval(hours => i), 'review', 3
from generate_series(1, 12) as i;
select tests.as_user('cccccccc-0000-0000-0000-000000000003');

select results_eq(
  $$select count(*)::int, count(*) filter (where kind = 'due')::int
    from public.build_session('xa', 'xb', 10)$$,
  $$values (10, 10)$$,
  '12 vencidas con N=10: 10 filas, todas due'
);
select results_eq(
  $$select concept_id from public.build_session('xa', 'xb', 10)$$,
  $$select (910000 + i)::bigint from generate_series(12, 3, -1) as i$$,
  '12 vencidas con N=10: salen las 10 más atrasadas, de más a menos'
);

-- 5 falladas y N=10: como mucho ceil(0.2 * 10) = 2
select tests.as_postgres();
delete from public.card_states where user_id = 'cccccccc-0000-0000-0000-000000000003';
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, last_rating, lapses)
select 'cccccccc-0000-0000-0000-000000000003'::uuid, 910000 + i, 'xa', 'xb',
       now() + interval '3 days', 'review', 2, i
from generate_series(1, 5) as i
where i >= 3
union all
select 'cccccccc-0000-0000-0000-000000000003'::uuid, 910000 + i, 'xa', 'xb',
       now() + interval '3 days', 'relearning', 1, 0
from generate_series(1, 2) as i;
select tests.as_user('cccccccc-0000-0000-0000-000000000003');

select results_eq(
  $$select count(*) filter (where kind = 'leech')::int, count(*)::int
    from public.build_session('xa', 'xb', 10)$$,
  $$values (2, 10)$$,
  '5 falladas con N=10: 2 leech y el resto new'
);
select results_eq(
  $$select concept_id from public.build_session('xa', 'xb', 10) where kind = 'leech'$$,
  $$values (910005::bigint), (910004)$$,
  'las falladas salen por más lapsos primero'
);

-- Muchos lapsos pero último repaso acertado: no es fallada (no debe salir en cada sesión)
select tests.as_postgres();
delete from public.card_states where user_id = 'cccccccc-0000-0000-0000-000000000003';
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, last_rating, lapses)
values ('cccccccc-0000-0000-0000-000000000003', 910001, 'xa', 'xb', now() + interval '60 days', 'review', 3, 5);
select tests.as_user('cccccccc-0000-0000-0000-000000000003');
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 10) where kind = 'leech'$$,
  array[0],
  'con 5 lapsos pero último repaso good no sale como fallada'
);

-- 9 vencidas + 2 falladas con N=10: 9 due y 1 leech
select tests.as_postgres();
delete from public.card_states where user_id = 'cccccccc-0000-0000-0000-000000000003';
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, last_rating, lapses)
select 'cccccccc-0000-0000-0000-000000000003'::uuid, 910000 + i, 'xa', 'xb', now() - make_interval(hours => i), 'review', 3, 0
from generate_series(1, 9) as i
union all
select 'cccccccc-0000-0000-0000-000000000003'::uuid, 910000 + i, 'xa', 'xb', now() + interval '2 days', 'relearning', 1, 1
from generate_series(10, 11) as i;
select tests.as_user('cccccccc-0000-0000-0000-000000000003');
select results_eq(
  $$select count(*) filter (where kind = 'due')::int, count(*) filter (where kind = 'leech')::int, count(*)::int
    from public.build_session('xa', 'xb', 10)$$,
  $$values (9, 1, 10)$$,
  '9 vencidas + 2 falladas con N=10: 9 due, 1 leech'
);

-- Los filtros también se aplican a las falladas (910010/910011 son A1)
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 10, array['B1']) where kind = 'leech'$$,
  array[0],
  'el filtro de nivel también se aplica a las falladas'
);

-- Arrays vacíos = sin filtro
select results_eq(
  $$select count(*)::int from public.build_session('xa', 'xb', 5, '{}'::text[], '{}'::text[], '{}'::text[])$$,
  array[5],
  'filtros vacíos equivalen a no filtrar'
);

-- El progreso de otro par de idiomas no cuenta
select tests.as_postgres();
delete from public.card_states where user_id = 'cccccccc-0000-0000-0000-000000000003';
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase, last_rating)
values ('cccccccc-0000-0000-0000-000000000003', 910001, 'xb', 'xa', now() - interval '1 day', 'review', 3);
select tests.as_user('cccccccc-0000-0000-0000-000000000003');
select results_eq(
  $$select kind from public.build_session('xa', 'xb', 1)$$,
  $$values ('new'::text)$$,
  'una tarjeta vencida en xb->xa no cuenta como vencida en xa->xb'
);

-- Errores y permisos
select throws_ok(
  $$select * from public.build_session('xa', 'xb', 0)$$,
  '22023',
  null,
  'N debe ser al menos 1'
);
select throws_ok(
  $$select * from public.build_session('xa', 'xb', 201)$$,
  '22023',
  null,
  'N no puede pasar de 200'
);

-- Otro usuario no hereda el progreso
select tests.as_user('dddddddd-0000-0000-0000-000000000004');
select results_eq(
  $$select distinct kind from public.build_session('xa', 'xb', 10)$$,
  $$values ('new'::text)$$,
  'el progreso de un usuario no afecta a la sesión de otro'
);

select tests.as_postgres();
set local role anon;
select throws_ok(
  $$select * from public.build_session('xa', 'xb', 5)$$,
  '42501',
  null,
  'anon no puede pedir sesiones'
);

reset role;
select * from finish();
rollback;
