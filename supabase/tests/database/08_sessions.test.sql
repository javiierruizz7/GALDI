begin;
select plan(14);

insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');
insert into public.concepts (id, pos) overriding system value values (930801, 'noun');
insert into public.lexemes (concept_id, lang, text, is_primary)
values (930801, 'xa', 'perro', true), (930801, 'xb', 'dog', true);

select tests.create_user('a8a8a8a8-0000-0000-0000-000000000001');
select tests.create_user('b8b8b8b8-0000-0000-0000-000000000002');

select has_table('public', 'practice_sessions', 'existe practice_sessions');

-- Repaso mínimo con sesión
create function pg_temp.review(p_session uuid) returns void language sql as $$
  select public.record_review(
    p_review_id => gen_random_uuid(), p_concept_id => 930801, p_source => 'xa', p_target => 'xb',
    p_mode => 'text', p_rating => 3::smallint, p_answer => 'dog', p_correct => true,
    p_ms_elapsed => 1000, p_stability => 3.0, p_difficulty => 5.0, p_due => now() + interval '3 days',
    p_phase => 'review', p_step => null, p_reps => 1, p_lapses => 0, p_session_id => p_session
  );
$$;

select tests.as_user('a8a8a8a8-0000-0000-0000-000000000001');
select public.start_session('5e550000-0000-0000-0000-00000000000a', 'xa', 'xb', 'review');
select public.start_session('5e550000-0000-0000-0000-00000000000a', 'xa', 'xb', 'review');
select results_eq(
  $$select count(*)::int from public.practice_sessions where id = '5e550000-0000-0000-0000-00000000000a'$$,
  array[1], 'start_session es idempotente'
);
select throws_ok(
  $$select public.start_session('5e550000-0000-0000-0000-00000000000c', 'xa', 'xb', 'x')$$,
  '23514', null, 'tipo de sesión desconocido'
);
select throws_ok(
  $$insert into public.practice_sessions (id, user_id, source_lang, target_lang, kind)
    values (gen_random_uuid(), auth.uid(), 'xa', 'xb', 'review')$$,
  '42501', null, 'el cliente no puede insertar sesiones directamente'
);
select throws_ok(
  $$update public.practice_sessions set finished_at = now()$$,
  '42501', null, 'el cliente no puede actualizar sesiones directamente'
);

select lives_ok($$select pg_temp.review('5e550000-0000-0000-0000-00000000000a')$$,
  'record_review acepta la sesión propia');
select results_eq(
  $$select session_id from public.review_logs where user_id = auth.uid()$$,
  array['5e550000-0000-0000-0000-00000000000a'::uuid], 'el repaso guarda su sesión'
);

select public.finish_session('5e550000-0000-0000-0000-00000000000a', 20, 15, 3, 2);
select results_eq(
  $$select cards, first_try_correct, recovered, failed, finished_at is not null
    from public.practice_sessions where id = '5e550000-0000-0000-0000-00000000000a'$$,
  $$values (20, 15, 3, 2, true)$$, 'finish_session guarda el resumen y la hora'
);
select public.finish_session('5e550000-0000-0000-0000-00000000000a', 99, 99, 0, 0);
select results_eq(
  $$select cards from public.practice_sessions where id = '5e550000-0000-0000-0000-00000000000a'$$,
  array[20], 'una sesión terminada no se vuelve a terminar'
);

-- B no puede tocar la sesión de A
select tests.as_user('b8b8b8b8-0000-0000-0000-000000000002');
select throws_ok(
  $$select public.start_session('5e550000-0000-0000-0000-00000000000a', 'xa', 'xb', 'review')$$,
  '23505', null, 'id de sesión de otro usuario'
);
select throws_ok(
  $$select public.finish_session('5e550000-0000-0000-0000-00000000000a', 1, 1, 0, 0)$$,
  'P0002', null, 'no se puede terminar la sesión de otro'
);
select throws_ok(
  $$select pg_temp.review('5e550000-0000-0000-0000-00000000000a')$$,
  '42501', null, 'no se puede registrar un repaso en la sesión de otro'
);

-- Días practicados (zona horaria del perfil)
select tests.as_postgres();
insert into public.practice_sessions (id, user_id, source_lang, target_lang, kind, started_at, finished_at)
values
  (gen_random_uuid(), 'b8b8b8b8-0000-0000-0000-000000000002', 'es', 'en', 'lesson',
   '2026-12-03 10:00+00', '2026-12-03 10:10+00'),
  (gen_random_uuid(), 'b8b8b8b8-0000-0000-0000-000000000002', 'es', 'en', 'review',
   '2026-12-05 23:20+00', '2026-12-05 23:30+00'),
  (gen_random_uuid(), 'b8b8b8b8-0000-0000-0000-000000000002', 'es', 'en', 'review',
   '2026-12-08 10:00+00', null);
select tests.as_user('b8b8b8b8-0000-0000-0000-000000000002');
select results_eq(
  $$select day from public.get_practice_days('2026-12-01', '2026-12-31')$$,
  $$values ('2026-12-03'::date), ('2026-12-06'::date)$$,
  'días practicados: solo sesiones terminadas, en hora local'
);
select results_eq(
  $$select count(*)::int from public.practice_sessions$$,
  array[3], 'B solo ve sus sesiones'
);

select * from finish();
rollback;
