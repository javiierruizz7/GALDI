begin;
select plan(21);

insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');
insert into public.concepts (id, pos) overriding system value values (930001, 'noun');

select tests.create_user('ffffffff-0000-0000-0000-000000000006');
select tests.create_user('99999999-0000-0000-0000-000000000009');
update public.profiles set daily_goal = 2
where user_id = 'ffffffff-0000-0000-0000-000000000006';
-- Fechas fijas en los tests: el objetivo 2 rige "desde siempre", no desde el día real de ejecución.
delete from public.daily_goal_history where user_id = 'ffffffff-0000-0000-0000-000000000006';
insert into public.daily_goal_history (user_id, valid_from, goal)
values ('ffffffff-0000-0000-0000-000000000006', '1970-01-01', 2);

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

-- Horario de verano en Madrid (2026: 29 de marzo y 25 de octubre)
update public.profiles set tz = 'Europe/Madrid' where user_id = 'ffffffff-0000-0000-0000-000000000006';
select tests.as_postgres();
delete from public.review_logs where user_id = 'ffffffff-0000-0000-0000-000000000006';
insert into public.review_logs (id, user_id, concept_id, source_lang, target_lang, mode, rating, correct, reviewed_at)
values
  (gen_random_uuid(), 'ffffffff-0000-0000-0000-000000000006', 930001, 'xa', 'xb', 'text', 3, true, '2026-03-28 23:30:00+00'),
  (gen_random_uuid(), 'ffffffff-0000-0000-0000-000000000006', 930001, 'xa', 'xb', 'text', 3, true, '2026-10-24 22:30:00+00');
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select day from public.daily_progress order by day$$,
  $$values ('2026-03-29'::date), ('2026-10-25'::date)$$,
  'los cambios de horario de verano se respetan (00:30 locales caen en el día nuevo)'
);

-- Cambiar el objetivo no rompe la racha pasada: cada día se juzga con su objetivo
select tests.as_postgres();
delete from public.review_logs where user_id = 'ffffffff-0000-0000-0000-000000000006';
select pg_temp.add_logs('2026-12-07', 2);
select pg_temp.add_logs('2026-12-08', 2);
select pg_temp.add_logs('2026-12-09', 2);
insert into public.daily_goal_history (user_id, valid_from, goal)
values ('ffffffff-0000-0000-0000-000000000006', '2026-12-10', 3);
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select current_streak from public.get_streak('2026-12-10')$$,
  array[3],
  'subir el objetivo hoy no borra la racha conseguida con el objetivo anterior'
);
select results_eq(
  $$select current_streak from public.get_streak('2026-12-09')$$,
  array[3],
  'los días anteriores al cambio se siguen juzgando con su objetivo'
);

-- Bajar el objetivo no resucita una racha rota
select tests.as_postgres();
delete from public.review_logs where user_id = 'ffffffff-0000-0000-0000-000000000006';
delete from public.daily_goal_history
where user_id = 'ffffffff-0000-0000-0000-000000000006' and valid_from > '1970-01-01';
select pg_temp.add_logs('2026-12-07', 1);
select pg_temp.add_logs('2026-12-08', 1);
select pg_temp.add_logs('2026-12-09', 1);
insert into public.daily_goal_history (user_id, valid_from, goal)
values ('ffffffff-0000-0000-0000-000000000006', '2026-12-09', 1);
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select current_streak, today_count from public.get_streak('2026-12-09')$$,
  $$values (1, 1)$$,
  'bajar el objetivo solo cuenta desde el día del cambio'
);

-- Sin p_today: usa la fecha actual en la tz del perfil
select tests.as_postgres();
delete from public.review_logs where user_id = 'ffffffff-0000-0000-0000-000000000006';
insert into public.review_logs (id, user_id, concept_id, source_lang, target_lang, mode, rating, correct)
values (gen_random_uuid(), 'ffffffff-0000-0000-0000-000000000006', 930001, 'xa', 'xb', 'text', 3, true);
select tests.as_user('ffffffff-0000-0000-0000-000000000006');
select results_eq(
  $$select today_count from public.get_streak()$$,
  array[1],
  'get_streak() sin fecha cuenta el repaso hecho ahora como de hoy'
);

-- Historial de objetivos: alta y cambios
select tests.as_postgres();
select results_eq(
  $$select valid_from, goal from public.daily_goal_history
    where user_id = '99999999-0000-0000-0000-000000000009'$$,
  $$values ('1970-01-01'::date, 20)$$,
  'al crear el perfil se guarda su objetivo inicial como vigente desde siempre'
);
select tests.as_user('99999999-0000-0000-0000-000000000009');
update public.profiles set daily_goal = 30 where user_id = '99999999-0000-0000-0000-000000000009';
select results_eq(
  $$select goal from public.daily_goal_history
    where user_id = '99999999-0000-0000-0000-000000000009'
      and valid_from = (now() at time zone 'Europe/Madrid')::date$$,
  array[30],
  'cambiar el objetivo lo registra desde hoy (fecha local)'
);
select throws_ok(
  $$insert into public.daily_goal_history (user_id, valid_from, goal)
    values ('99999999-0000-0000-0000-000000000009', '2000-01-01', 1)$$,
  '42501',
  null,
  'el historial de objetivos no se escribe directamente'
);

-- Zona horaria inválida
select throws_ok(
  $$update public.profiles set tz = 'Mars/Base' where user_id = '99999999-0000-0000-0000-000000000009'$$,
  '22023',
  null,
  'no se puede guardar una zona horaria inexistente'
);
select tests.as_user('ffffffff-0000-0000-0000-000000000006');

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
