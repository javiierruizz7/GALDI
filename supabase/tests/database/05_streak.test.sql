begin;
select plan(12);

insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');
insert into public.concepts (id, pos) overriding system value values (930001, 'noun');

select tests.create_user('ffffffff-0000-0000-0000-000000000006');
select tests.create_user('99999999-0000-0000-0000-000000000009');
update public.profiles set daily_goal = 2
where user_id = 'ffffffff-0000-0000-0000-000000000006';

-- Inserta p_n repasos del usuario F a mediodía (hora de Madrid) del día p_day.
create function pg_temp.add_logs(p_day date, p_n int, p_correct boolean default true)
returns void language sql as $$
  insert into public.review_logs (id, user_id, concept_id, source_lang, target_lang, mode, rating, correct, reviewed_at)
  select gen_random_uuid(), 'ffffffff-0000-0000-0000-000000000006', 930001, 'xa', 'xb', 'text', 3, p_correct,
         (p_day + time '12:00') at time zone 'Europe/Madrid'
  from generate_series(1, p_n);
$$;

-- Usuario sin repasos
select tests.as_user('99999999-0000-0000-0000-000000000009');
select results_eq(
  $$select current_streak, today_count, daily_goal from public.get_streak('2026-12-09')$$,
  $$values (0, 0, 20)$$,
  'sin repasos: racha 0, 0 hoy, objetivo por defecto 20'
);
select tests.as_postgres();

-- D-2, D-1 y D completos -> 3
select pg_temp.add_logs('2026-12-07', 2);
select pg_temp.add_logs('2026-12-08', 2);
select pg_temp.add_logs('2026-12-09', 2);
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select current_streak, today_count, daily_goal from public.get_streak('2026-12-09')$$,
  $$values (3, 2, 2)$$,
  '3 días seguidos con objetivo cumplido: racha 3'
);
select tests.as_postgres();

-- D a medias -> la racha sigue contando hasta ayer
delete from public.review_logs where user_id = 'ffffffff-0000-0000-0000-000000000006';
select pg_temp.add_logs('2026-12-07', 2);
select pg_temp.add_logs('2026-12-08', 3);
select pg_temp.add_logs('2026-12-09', 1);
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select current_streak, today_count from public.get_streak('2026-12-09')$$,
  $$values (2, 1)$$,
  'hoy a medias no rompe la racha: 2 (y 1 hoy)'
);
select tests.as_postgres();

-- Ayer vacío: hoy completo -> 1; hoy a medias -> 0
delete from public.review_logs where user_id = 'ffffffff-0000-0000-0000-000000000006';
select pg_temp.add_logs('2026-12-07', 2);
select pg_temp.add_logs('2026-12-09', 2);
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select current_streak from public.get_streak('2026-12-09')$$,
  array[1],
  'ayer vacío y hoy cumplido: racha 1'
);
select results_eq(
  $$select current_streak from public.get_streak('2026-12-10')$$,
  array[1],
  'hoy (día 10) sin repasos, ayer cumplido y anteayer vacío: la racha 1 sigue viva'
);
select tests.as_postgres();

delete from public.review_logs where user_id = 'ffffffff-0000-0000-0000-000000000006';
select pg_temp.add_logs('2026-12-07', 2);
select pg_temp.add_logs('2026-12-09', 1);
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select current_streak from public.get_streak('2026-12-09')$$,
  array[0],
  'ayer vacío y hoy a medias: racha 0'
);
select tests.as_postgres();

-- Un día por debajo del objetivo corta la racha
delete from public.review_logs where user_id = 'ffffffff-0000-0000-0000-000000000006';
select pg_temp.add_logs('2026-12-06', 2);
select pg_temp.add_logs('2026-12-07', 1);
select pg_temp.add_logs('2026-12-08', 2);
select pg_temp.add_logs('2026-12-09', 2);
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select current_streak from public.get_streak('2026-12-09')$$,
  array[2],
  'un día por debajo del objetivo corta la racha'
);
select tests.as_postgres();

-- Zona horaria: 22:30 UTC = 23:30 Madrid (día 9); 23:30 UTC = 00:30 Madrid (día 10)
delete from public.review_logs where user_id = 'ffffffff-0000-0000-0000-000000000006';
insert into public.review_logs (id, user_id, concept_id, source_lang, target_lang, mode, rating, correct, reviewed_at)
values
  (gen_random_uuid(), 'ffffffff-0000-0000-0000-000000000006', 930001, 'xa', 'xb', 'text', 3, true,  '2026-12-09 22:30:00+00'),
  (gen_random_uuid(), 'ffffffff-0000-0000-0000-000000000006', 930001, 'xa', 'xb', 'text', 1, false, '2026-12-09 23:30:00+00');
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select day, cards, correct from public.daily_progress order by day$$,
  $$values ('2026-12-09'::date, 1, 1), ('2026-12-10'::date, 1, 0)$$,
  'el día se calcula en la zona horaria del perfil (Europe/Madrid)'
);

-- Cambiar la zona horaria del perfil cambia el reparto por días
update public.profiles set tz = 'UTC' where user_id = 'ffffffff-0000-0000-0000-000000000006';
select results_eq(
  $$select day, cards from public.daily_progress order by day$$,
  $$values ('2026-12-09'::date, 2)$$,
  'con tz UTC ambos repasos caen el día 9'
);

-- Aislamiento entre usuarios
select tests.as_user('99999999-0000-0000-0000-000000000009');
select results_eq(
  $$select count(*)::int from public.daily_progress$$,
  array[0],
  'un usuario no ve el progreso diario de otro'
);

-- Sin sesión
select tests.as_postgres();
set local role anon;
select throws_ok(
  $$select * from public.get_streak('2026-12-09')$$,
  '42501',
  null,
  'anon no puede consultar la racha'
);
select throws_ok(
  $$select * from public.daily_progress$$,
  '42501',
  null,
  'anon no puede leer daily_progress'
);

reset role;
select * from finish();
rollback;
