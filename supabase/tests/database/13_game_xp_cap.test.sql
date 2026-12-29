begin;
select plan(3);

-- El tope de XP sale de los repasos guardados en la sesión, no de lo que
-- diga el cliente en p_cards.
select tests.create_user('a1300000-0000-0000-0000-000000000001');
select tests.as_user('a1300000-0000-0000-0000-000000000001');
select public.start_session('5e130000-0000-0000-0000-000000000001', 'es', 'en', 'review');
select public.start_session('5e130000-0000-0000-0000-000000000002', 'es', 'en', 'review');

select tests.as_postgres();
select tests.log_reviews('a1300000-0000-0000-0000-000000000001', '5e130000-0000-0000-0000-000000000001', 2);
select tests.as_user('a1300000-0000-0000-0000-000000000001');

select public.finish_session('5e130000-0000-0000-0000-000000000001', 10000, 10000, 0, 0, p_xp => 100000);
select public.finish_session('5e130000-0000-0000-0000-000000000002', 10000, 10000, 0, 0, p_xp => 100000);
select results_eq(
  $$select xp from public.practice_sessions where id = '5e130000-0000-0000-0000-000000000001'$$,
  array[90], 'con 2 repasos guardados, como mucho 90 XP aunque diga 10 000 tarjetas'
);
select results_eq(
  $$select xp from public.practice_sessions where id = '5e130000-0000-0000-0000-000000000002'$$,
  array[0], 'sin repasos guardados, 0 XP'
);
select results_eq(
  $$select xp_total from public.get_player()$$, array[90], 'el jugador no gana XP inventado'
);

select * from finish();
rollback;
