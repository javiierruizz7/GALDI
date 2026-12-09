begin;
select plan(22);

insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');
insert into public.concepts (id, pos) overriding system value values (920001, 'noun'), (920002, 'noun');
insert into public.lexemes (concept_id, lang, text, is_primary)
values (920001, 'xa', 'perro', true), (920001, 'xb', 'dog', true);
-- 920002 no tiene palabras en xa/xb

select tests.as_user('eeeeeeee-0000-0000-0000-000000000005');

-- Primer repaso: crea log y estado
select lives_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a001', 920001, 'xa', 'xb', 'text', 3::smallint, 'dog', true, 1500,
      2.5, 5.0, '2026-12-12 10:00+00', 'learning', 1, 1, 0)$$,
  'primer repaso se guarda'
);
select results_eq(
  $$select count(*)::int from public.review_logs where concept_id = 920001$$,
  array[1],
  'hay 1 log tras el primer repaso'
);
select results_eq(
  $$select user_id, reps, last_rating::int, phase, due from public.card_states where concept_id = 920001$$,
  $$values ('eeeeeeee-0000-0000-0000-000000000005'::uuid, 1, 3, 'learning'::text, '2026-12-12 10:00+00'::timestamptz)$$,
  'el estado de la tarjeta queda guardado a nombre del usuario actual'
);
select results_eq(
  $$select user_id, mode, rating::int, answer, correct, ms_elapsed, reviewed_at = now()
    from public.review_logs where id = '00000000-0000-0000-0000-00000000a001'$$,
  $$values ('eeeeeeee-0000-0000-0000-000000000005'::uuid, 'text'::text, 3, 'dog'::text, true, 1500, true)$$,
  'el log guarda usuario, modo, nota, respuesta, acierto y tiempo; la hora la pone el servidor'
);

-- Reintento de red: mismo review_id no duplica ni avanza la tarjeta
select lives_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a001', 920001, 'xa', 'xb', 'text', 3::smallint, 'dog', true, 1500,
      9.9, 5.0, '2026-12-30 10:00+00', 'review', null, 2, 0)$$,
  'reenviar el mismo repaso no da error'
);
select results_eq(
  $$select count(*)::int from public.review_logs where concept_id = 920001$$,
  array[1],
  'reenviar el mismo repaso no duplica el log'
);
select results_eq(
  $$select reps, due from public.card_states where concept_id = 920001$$,
  $$values (1, '2026-12-12 10:00+00'::timestamptz)$$,
  'reenviar el mismo repaso no avanza la tarjeta'
);

-- Segundo repaso distinto: actualiza el estado
select public.record_review(
  '00000000-0000-0000-0000-00000000a002', 920001, 'xa', 'xb', 'voice', 1::smallint, 'duck', false, 3000,
  1.1, 6.0, '2026-12-10 10:10+00', 'relearning', 0, 2, 1);
select results_eq(
  $$select reps, lapses, last_rating::int, phase, due from public.card_states where concept_id = 920001$$,
  $$values (2, 1, 1, 'relearning'::text, '2026-12-10 10:10+00'::timestamptz)$$,
  'un repaso nuevo actualiza la tarjeta'
);
select results_eq(
  $$select count(*)::int from public.review_logs where concept_id = 920001$$,
  array[2],
  'un repaso nuevo añade otro log'
);

-- Reintento que llega tarde (calculado sobre un estado anterior): se registra, pero no retrocede la tarjeta
select public.record_review(
  '00000000-0000-0000-0000-00000000a003', 920001, 'xa', 'xb', 'text', 3::smallint, 'dog', true, 900,
  2.5, 5.0, '2026-12-20 10:00+00', 'review', null, 1, 0);
select results_eq(
  $$select reps, phase, due from public.card_states where concept_id = 920001$$,
  $$values (2, 'relearning'::text, '2026-12-10 10:10+00'::timestamptz)$$,
  'un repaso con reps no mayor que el guardado no retrocede la tarjeta'
);
select results_eq(
  $$select count(*)::int from public.review_logs where concept_id = 920001$$,
  array[3],
  'el repaso tardío sí queda en el historial'
);

-- Validaciones
select throws_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a010', 920001, 'xa', 'xb', 'text', 7::smallint, 'x', false, 10,
      1.0, 1.0, now(), 'learning', 0, 3, 1)$$,
  '23514',
  null,
  'rating fuera de 1..4 se rechaza'
);
select throws_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a011', 920001, 'xb', 'xb', 'text', 3::smallint, 'dog', true, 10,
      1.0, 1.0, now(), 'learning', 0, 3, 0)$$,
  '22023',
  null,
  'idioma base y objetivo iguales se rechaza'
);
select throws_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a012', 920001, 'xa', 'xb', 'text', 3::smallint, 'dog', true, 10,
      1.0, 1.0, now(), 'learning', 0, 3, 0, 'whatever')$$,
  '22023',
  null,
  'actividad desconocida se rechaza'
);
select throws_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a013', 920002, 'xa', 'xb', 'text', 3::smallint, 'dog', true, 10,
      1.0, 1.0, now(), 'learning', 0, 1, 0)$$,
  '22023',
  null,
  'concepto sin palabras en esos idiomas se rechaza'
);
select throws_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a014', 920001, 'xa', 'xb', 'text', 3::smallint, repeat('x', 201), true, 10,
      1.0, 1.0, now(), 'learning', 0, 3, 0)$$,
  '22023',
  null,
  'respuesta de más de 200 caracteres se rechaza'
);

-- Un id ya usado por otro usuario no se descarta en silencio
select tests.as_user('12121212-0000-0000-0000-000000000012');
select throws_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a001', 920001, 'xa', 'xb', 'text', 3::smallint, 'dog', true, 10,
      1.0, 1.0, now(), 'learning', 0, 1, 0)$$,
  '23505',
  null,
  'reutilizar un review_id de otro usuario da error'
);

-- Sin escritura directa: todo pasa por record_review
select throws_ok(
  $$insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase)
    values ('12121212-0000-0000-0000-000000000012', 920001, 'xa', 'xb', now(), 'learning')$$,
  '42501',
  null,
  'no se puede insertar card_states directamente'
);
select throws_ok(
  $$insert into public.review_logs (id, user_id, concept_id, source_lang, target_lang, mode, rating, correct)
    values (gen_random_uuid(), '12121212-0000-0000-0000-000000000012', 920001, 'xa', 'xb', 'text', 3, true)$$,
  '42501',
  null,
  'no se puede insertar review_logs directamente'
);
select tests.as_user('eeeeeeee-0000-0000-0000-000000000005');
select throws_ok(
  $$update public.card_states set reps = 99 where concept_id = 920001$$,
  '42501',
  null,
  'no se puede modificar card_states directamente'
);
select throws_ok(
  $$delete from public.review_logs where concept_id = 920001$$,
  '42501',
  null,
  'no se puede borrar el historial directamente'
);

select tests.as_postgres();
set local role anon;
select throws_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a020', 920001, 'xa', 'xb', 'text', 3::smallint, 'dog', true, 10,
      1.0, 1.0, now(), 'learning', 0, 1, 0)$$,
  '42501',
  null,
  'anon no puede guardar repasos'
);

reset role;
select * from finish();
rollback;
