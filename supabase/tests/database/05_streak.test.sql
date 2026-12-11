-- Racha sin objetivo diario: un día cuenta si se termina al menos una sesión
-- (días en la zona horaria del perfil). Reescrito en el Plan 3a con permiso del autor.
begin;
select plan(11);

select tests.create_user('ffffffff-0000-0000-0000-000000000006');
select tests.create_user('99999999-0000-0000-0000-000000000009');

-- Sesión de p_user empezada y (si p_finished) terminada a mediodía (Madrid) del día p_day.
create function pg_temp.add_session(
  p_day date,
  p_finished boolean default true,
  p_user uuid default 'ffffffff-0000-0000-0000-000000000006'
)
returns void language sql as $$
  insert into public.practice_sessions (id, user_id, source_lang, target_lang, kind, started_at, finished_at)
  values (
    gen_random_uuid(), p_user, 'es', 'en', 'review',
    (p_day + time '11:50') at time zone 'Europe/Madrid',
    case when p_finished then (p_day + time '12:00') at time zone 'Europe/Madrid' end
  );
$$;

create function pg_temp.reset() returns void language sql as $$
  delete from public.practice_sessions;
$$;

create function pg_temp.streak(p_today date)
returns table (current_streak int, practiced_today boolean)
language plpgsql as $$
begin
  perform tests.as_user('ffffffff-0000-0000-0000-000000000006');
  return query select * from public.get_streak(p_today);
  perform tests.as_postgres();
end;
$$;

select results_eq($$select * from pg_temp.streak('2026-12-09')$$, $$values (0, false)$$,
  'sin sesiones: racha 0');

select pg_temp.add_session('2026-12-07');
select pg_temp.add_session('2026-12-08');
select pg_temp.add_session('2026-12-09');
select results_eq($$select * from pg_temp.streak('2026-12-09')$$, $$values (3, true)$$,
  '3 días seguidos con sesión terminada: racha 3');

select pg_temp.reset();
select pg_temp.add_session('2026-12-07');
select pg_temp.add_session('2026-12-08');
select results_eq($$select * from pg_temp.streak('2026-12-09')$$, $$values (2, false)$$,
  'hoy aún sin practicar no rompe la racha de ayer');

select pg_temp.reset();
select pg_temp.add_session('2026-12-07');
select pg_temp.add_session('2026-12-09');
select results_eq($$select * from pg_temp.streak('2026-12-09')$$, $$values (1, true)$$,
  'ayer vacío y hoy practicado: racha 1');

select pg_temp.reset();
select pg_temp.add_session('2026-12-08');
select pg_temp.add_session('2026-12-09', false);
select results_eq($$select * from pg_temp.streak('2026-12-09')$$, $$values (1, false)$$,
  'una sesión sin terminar hoy no cuenta');

select pg_temp.reset();
select pg_temp.add_session('2026-12-09');
select pg_temp.add_session('2026-12-09');
select results_eq($$select * from pg_temp.streak('2026-12-09')$$, $$values (1, true)$$,
  'dos sesiones el mismo día cuentan como un día');

select pg_temp.reset();
insert into public.practice_sessions (id, user_id, source_lang, target_lang, kind, started_at, finished_at)
values (gen_random_uuid(), 'ffffffff-0000-0000-0000-000000000006', 'es', 'en', 'review',
        timestamptz '2026-12-09 23:20+00', timestamptz '2026-12-09 23:30+00');
select results_eq($$select * from pg_temp.streak('2026-12-10')$$, $$values (1, true)$$,
  'terminada a las 23:30 UTC cuenta como el día siguiente en Madrid');

select pg_temp.reset();
select pg_temp.add_session('2026-12-09', true, '99999999-0000-0000-0000-000000000009');
select results_eq($$select * from pg_temp.streak('2026-12-09')$$, $$values (0, false)$$,
  'las sesiones de otro usuario no cuentan en mi racha');

select hasnt_column('public', 'profiles', 'daily_goal', 'ya no hay objetivo diario');
select hasnt_table('public', 'daily_goal_history', 'ya no hay historial de objetivos');
select hasnt_view('public', 'daily_progress', 'ya no hay vista de progreso por objetivo');

select * from finish();
rollback;
