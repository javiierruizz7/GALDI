begin;
select plan(17);

-- Usa el vocabulario de muestra (seed): islas en inglés A1 y A2.
select tests.create_user('a1100000-0000-0000-0000-000000000001');
select tests.create_user('b1100000-0000-0000-0000-000000000002');
select tests.create_user('c1100000-0000-0000-0000-000000000003');

select has_table('public', 'user_achievements', 'existe user_achievements');

-- 1. XP, combo y voz
select tests.as_user('a1100000-0000-0000-0000-000000000001');
select public.start_session('5e110000-0000-0000-0000-000000000001', 'es', 'en', 'review');
-- Repasos guardados en la sesión (el tope de XP sale de ellos).
select tests.as_postgres();
select tests.log_reviews('a1100000-0000-0000-0000-000000000001', '5e110000-0000-0000-0000-000000000001', 3);
select tests.as_user('a1100000-0000-0000-0000-000000000001');
select results_eq(
  $$select array_agg(code order by code) from public.finish_session(
      '5e110000-0000-0000-0000-000000000001', 10, 8, 1, 1,
      p_xp => 120, p_best_combo => 10, p_mode => 'voice')$$,
  $$values (array['combo_10', 'first_voice'])$$,
  'finish_session devuelve los logros nuevos'
);
select results_eq(
  $$select xp, best_combo, mode from public.practice_sessions
    where id = '5e110000-0000-0000-0000-000000000001'$$,
  $$values (120, 10, 'voice')$$, 'guarda xp, mejor combo y modo'
);
select is_empty(
  $$select * from public.finish_session(
      '5e110000-0000-0000-0000-000000000001', 10, 8, 1, 1,
      p_xp => 500, p_best_combo => 30, p_mode => 'voice')$$,
  'una segunda llamada no devuelve nada'
);
select results_eq(
  $$select (select xp from public.practice_sessions
            where id = '5e110000-0000-0000-0000-000000000001'),
           (select count(*)::int from public.user_achievements)$$,
  $$values (120, 2)$$, 'ni cambia el XP ni duplica logros'
);

-- 2. XP acotado
select public.start_session('5e110000-0000-0000-0000-000000000002', 'es', 'en', 'review');
select tests.as_postgres();
select tests.log_reviews('a1100000-0000-0000-0000-000000000001', '5e110000-0000-0000-0000-000000000002', 10);
select tests.as_user('a1100000-0000-0000-0000-000000000001');
select public.finish_session('5e110000-0000-0000-0000-000000000002', 10, 10, 0, 0, p_xp => 100000);
select public.start_session('5e110000-0000-0000-0000-000000000003', 'es', 'en', 'review');
select public.finish_session('5e110000-0000-0000-0000-000000000003', 10, 0, 0, 10, p_xp => -5);
select results_eq(
  $$select xp from public.practice_sessions
    where id in ('5e110000-0000-0000-0000-000000000002', '5e110000-0000-0000-0000-000000000003')
    order by xp$$,
  array[0, 450], 'el XP se acota a 0 .. repasos guardados · 45'
);
select results_eq(
  $$select xp_total, xp_week, achievements from public.get_player()$$,
  $$values (570, 570, array['combo_10', 'first_voice'])$$, 'get_player del usuario actual'
);

-- 3. B no ve lo de A
select tests.as_user('b1100000-0000-0000-0000-000000000002');
select results_eq(
  $$select xp_total, achievements from public.get_player()$$,
  $$values (0, array[]::text[])$$, 'B tiene su propio jugador vacío'
);
select is_empty($$select * from public.user_achievements$$, 'B no ve los logros de A');
select throws_ok(
  $$insert into public.user_achievements (user_id, code)
    values ('b1100000-0000-0000-0000-000000000002', 'streak_100')$$,
  '42501', null, 'nadie se da logros a mano'
);
select throws_ok(
  $$select public.award_achievements('b1100000-0000-0000-0000-000000000002', 99)$$,
  '42501', null, 'award_achievements no es para clientes'
);

-- 4. Palabras aprendidas, mar completo, primera ciudad y archipiélago
select tests.as_postgres();
insert into public.card_states (user_id, concept_id, source_lang, target_lang, activity,
  stability, difficulty, due, phase, reps, lapses, last_review)
select 'b1100000-0000-0000-0000-000000000002', x.concept_id, 'es', 'en', 'flashcard',
  30, 5, now() + interval '30 days', 'review', 5, 0, now()
from (select distinct lc.concept_id from public.lesson_concepts lc
      join public.lessons l on l.id = lc.lesson_id
      where l.lang = 'en' and l.cefr = 'A1') x;
select tests.as_user('b1100000-0000-0000-0000-000000000002');
select public.start_session('5e110000-0000-0000-0000-000000000004', 'es', 'en', 'review');
select results_eq(
  $$select array_agg(code order by code) from public.finish_session(
      '5e110000-0000-0000-0000-000000000004', 5, 5, 0, 0, p_xp => 50)$$,
  $$values (array['archipelago_done', 'first_city', 'learned_50', 'sea_A1'])$$,
  'todas las A1 dominadas: aprendidas, mar, ciudad y archipiélago'
);
select ok(
  not exists (select 1 from public.user_achievements where code = 'sea_A2'),
  'el mar A2 no está completo'
);

-- 5. Racha de 3 días
select tests.as_postgres();
insert into public.practice_sessions (id, user_id, source_lang, target_lang, kind, started_at, finished_at)
values
  ('5e110000-0000-0000-0000-0000000000c1', 'c1100000-0000-0000-0000-000000000003', 'es', 'en', 'review',
   now() - interval '2 days', now() - interval '2 days'),
  ('5e110000-0000-0000-0000-0000000000c2', 'c1100000-0000-0000-0000-000000000003', 'es', 'en', 'review',
   now() - interval '1 day', now() - interval '1 day');
select tests.as_user('c1100000-0000-0000-0000-000000000003');
select public.start_session('5e110000-0000-0000-0000-0000000000c3', 'es', 'en', 'review');
select results_eq(
  $$select array_agg(code) from public.finish_session(
      '5e110000-0000-0000-0000-0000000000c3', 5, 5, 0, 0, p_xp => 50)$$,
  $$values (array['streak_3'])$$, 'tres días seguidos → streak_3'
);
select results_eq(
  $$select count(*)::int from public.user_achievements$$,
  array[1], 'C solo ve sus logros'
);

-- 6. La firma antigua sigue funcionando
select public.start_session('5e110000-0000-0000-0000-0000000000c4', 'es', 'en', 'review');
select lives_ok(
  $$select public.finish_session('5e110000-0000-0000-0000-0000000000c4', 1, 1, 0, 0)$$,
  'finish_session con 5 parámetros'
);
select results_eq(
  $$select xp, mode from public.practice_sessions where id = '5e110000-0000-0000-0000-0000000000c4'$$,
  $$values (0, null::text)$$, 'sin XP ni modo por defecto'
);

select * from finish();
rollback;
