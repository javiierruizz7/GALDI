begin;
select plan(16);

select tests.create_user('a1200000-0000-0000-0000-000000000001');
select tests.create_user('b1200000-0000-0000-0000-000000000002');
select tests.create_user('c1200000-0000-0000-0000-000000000003');
update public.profiles set nickname = 'ana_r' where user_id = 'a1200000-0000-0000-0000-000000000001';
update public.profiles set nickname = 'bea_r' where user_id = 'b1200000-0000-0000-0000-000000000002';
update public.profiles set nickname = 'cris_r' where user_id = 'c1200000-0000-0000-0000-000000000003';

create function pg_temp.session(p_user uuid, p_xp int, p_at timestamptz) returns void
language sql as $$
  insert into public.practice_sessions (id, user_id, source_lang, target_lang, kind,
    started_at, finished_at, cards, xp)
  values (gen_random_uuid(), p_user, 'es', 'en', 'review', p_at, p_at, 10, p_xp);
$$;

-- 1. Ranking de esta semana
select pg_temp.session('a1200000-0000-0000-0000-000000000001', 300, now());
select pg_temp.session('b1200000-0000-0000-0000-000000000002', 200, now());
select tests.as_user('a1200000-0000-0000-0000-000000000001');
select results_eq(
  $$select rank, nickname, xp, is_me, hidden from public.get_weekly_ranking()
    where nickname in ('ana_r', 'bea_r') order by rank$$,
  $$values (1, 'ana_r', 300, true, false), (2, 'bea_r', 200, false, false)$$,
  'A ve el ranking con su fila marcada'
);
select is(
  (select proargnames from pg_proc
   where proname = 'get_weekly_ranking' and pronamespace = 'public'::regnamespace),
  array['p_week_start', 'rank', 'nickname', 'vehicle', 'vehicle_color', 'xp', 'is_me', 'hidden'],
  'el ranking solo expone nick, vehículo y XP'
);

-- 2. Ocultarse
select tests.as_user('b1200000-0000-0000-0000-000000000002');
update public.profiles set hide_from_ranking = true
  where user_id = 'b1200000-0000-0000-0000-000000000002';
select results_eq(
  $$select rank, nickname, hidden from public.get_weekly_ranking()
    where nickname in ('ana_r', 'bea_r') order by rank$$,
  $$values (1, 'ana_r', false), (2, 'bea_r', true)$$,
  'B oculto se ve a sí mismo marcado'
);
select tests.as_user('a1200000-0000-0000-0000-000000000001');
select is_empty(
  $$select 1 from public.get_weekly_ranking() where nickname = 'bea_r'$$,
  'A ya no ve a B'
);

-- 3. Límite de la semana (Europe/Madrid, UTC+1 en invierno)
select tests.as_postgres();
select pg_temp.session('c1200000-0000-0000-0000-000000000003', 70, '2026-11-29 22:30:00+00'); -- dom 23:30
select pg_temp.session('c1200000-0000-0000-0000-000000000003', 40, '2026-11-29 23:30:00+00'); -- lun 00:30
select tests.as_user('a1200000-0000-0000-0000-000000000001');
select results_eq(
  $$select xp from public.get_weekly_ranking('2026-11-23') where nickname = 'cris_r'$$,
  array[70], 'el domingo 23:30 en Madrid cuenta en su semana'
);
select results_eq(
  $$select xp from public.get_weekly_ranking('2026-11-30') where nickname = 'cris_r'$$,
  array[40], 'el lunes 00:30 en Madrid cuenta en la siguiente'
);

-- 4. Ganador de una semana terminada
select tests.as_postgres();
select pg_temp.session('a1200000-0000-0000-0000-000000000001', 30, '2026-11-25 10:00:00+00');
select tests.as_user('a1200000-0000-0000-0000-000000000001');
select public.start_session('5e120000-0000-0000-0000-000000000001', 'es', 'en', 'review');
select is_empty(
  $$select * from public.finish_session('5e120000-0000-0000-0000-000000000001', 1, 1, 0, 0, p_xp => 10)$$,
  'A no ganó: esa semana C tenía 70'
);
select tests.as_user('c1200000-0000-0000-0000-000000000003');
select public.start_session('5e120000-0000-0000-0000-000000000002', 'es', 'en', 'review');
select results_eq(
  $$select array_agg(code) from public.finish_session(
      '5e120000-0000-0000-0000-000000000002', 1, 1, 0, 0, p_xp => 10)$$,
  $$values (array['ranking_winner'])$$, 'C ganó semanas terminadas'
);
select tests.as_user('b1200000-0000-0000-0000-000000000002');
select public.start_session('5e120000-0000-0000-0000-000000000003', 'es', 'en', 'review');
select is_empty(
  $$select * from public.finish_session('5e120000-0000-0000-0000-000000000003', 1, 1, 0, 0, p_xp => 10)$$,
  'B no ganó ninguna semana terminada'
);

-- 5. Desbloqueos validados en servidor
select tests.as_user('b1200000-0000-0000-0000-000000000002');
select throws_ok(
  $$update public.profiles set vehicle = 'train' where user_id = 'b1200000-0000-0000-0000-000000000002'$$,
  '42501', null, 'tren bloqueado con poco XP'
);
select throws_ok(
  $$update public.profiles set vehicle_color = 'night' where user_id = 'b1200000-0000-0000-0000-000000000002'$$,
  '42501', null, 'color noche bloqueado sin racha de 30'
);
select lives_ok(
  $$update public.profiles set vehicle = 'plane', vehicle_color = 'pink'
    where user_id = 'b1200000-0000-0000-0000-000000000002'$$,
  'lo libre se puede elegir'
);
select tests.as_postgres();
select pg_temp.session('b1200000-0000-0000-0000-000000000002', 4475, now() - interval '20 days');
select tests.as_user('b1200000-0000-0000-0000-000000000002');
select lives_ok(
  $$update public.profiles set vehicle = 'train', vehicle_color = 'gold'
    where user_id = 'b1200000-0000-0000-0000-000000000002'$$,
  'con nivel 10 se desbloquean el tren y el dorado'
);

-- 6. Sellos de oro
select tests.as_postgres();
insert into public.card_states (user_id, concept_id, source_lang, target_lang, activity,
  stability, difficulty, due, phase, reps, lapses, last_review)
select 'a1200000-0000-0000-0000-000000000001', c.id, 'es', 'en', 'flashcard',
  case when c.rn = 1 then 30 else 10 end, 5, now() + interval '9 days', 'review', 4, 0, now()
from (select x.id, row_number() over (order by x.id) as rn
      from (select distinct lc.concept_id as id from public.lesson_concepts lc
            order by 1 limit 2) x) c;
select tests.as_user('a1200000-0000-0000-0000-000000000001');
select results_eq(
  $$select count(*)::int from public.get_gold_stamps()$$, array[1],
  'solo las dominadas propias'
);
select ok(
  (select prompt is not null and answer is not null and cefr is not null from public.get_gold_stamps()),
  'con su palabra, respuesta y nivel'
);
select tests.as_user('b1200000-0000-0000-0000-000000000002');
select is_empty($$select * from public.get_gold_stamps()$$, 'B no ve los sellos de A');

select * from finish();
rollback;
