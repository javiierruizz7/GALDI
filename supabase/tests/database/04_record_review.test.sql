begin;
select plan(10);

insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');
insert into public.concepts (id, pos) overriding system value values (920001, 'noun');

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

-- Validaciones y permisos
select throws_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a003', 920001, 'xa', 'xb', 'text', 7::smallint, 'x', false, 10,
      1.0, 1.0, now(), 'learning', 0, 3, 1)$$,
  '23514',
  null,
  'rating fuera de 1..4 se rechaza'
);

select tests.as_postgres();
set local role anon;
select throws_ok(
  $$select public.record_review(
      '00000000-0000-0000-0000-00000000a004', 920001, 'xa', 'xb', 'text', 3::smallint, 'dog', true, 10,
      1.0, 1.0, now(), 'learning', 0, 1, 0)$$,
  '42501',
  null,
  'anon no puede guardar repasos'
);

reset role;
select * from finish();
rollback;
