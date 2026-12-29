-- Plan 3a: sesiones de práctica y racha sin objetivo diario.
-- Un día cuenta para la racha si el usuario termina al menos una sesión (hora local del perfil).

-- 1. Fuera el objetivo diario.
drop trigger profiles_record_daily_goal_insert on public.profiles;
drop trigger profiles_record_daily_goal_update on public.profiles;
drop function public.record_daily_goal();
drop table public.daily_goal_history;
drop function public.get_streak(date);
drop view public.daily_progress;
alter table public.profiles drop column daily_goal;

-- 2. Sesiones.
create table public.practice_sessions (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  source_lang text not null references public.languages (code),
  target_lang text not null references public.languages (code),
  kind text not null check (kind in ('lesson', 'review', 'custom', 'retry')),
  lesson_id bigint references public.lessons (id) on delete set null,
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  cards int check (cards >= 0),
  first_try_correct int check (first_try_correct >= 0),
  recovered int check (recovered >= 0),
  failed int check (failed >= 0)
);
create index practice_sessions_user_finished on public.practice_sessions (user_id, finished_at);
create index practice_sessions_user_started on public.practice_sessions (user_id, started_at);

alter table public.practice_sessions enable row level security;
revoke all on public.practice_sessions from anon, authenticated;
grant select on public.practice_sessions to authenticated;
create policy practice_sessions_own on public.practice_sessions for select to authenticated
  using (user_id = (select auth.uid()));

create function public.start_session(
  p_id uuid,
  p_source text,
  p_target text,
  p_kind text,
  p_lesson_id bigint default null
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_inserted int;
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  insert into public.practice_sessions (id, user_id, source_lang, target_lang, kind, lesson_id)
  values (p_id, v_uid, p_source, p_target, p_kind, p_lesson_id)
  on conflict (id) do nothing;
  get diagnostics v_inserted = row_count;
  if v_inserted = 0 and not exists (
    select 1 from public.practice_sessions s where s.id = p_id and s.user_id = v_uid
  ) then
    raise exception 'id de sesión ya usado' using errcode = '23505';
  end if;
end;
$$;

create function public.finish_session(
  p_id uuid,
  p_cards int,
  p_first_try_correct int,
  p_recovered int,
  p_failed int
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  if not exists (select 1 from public.practice_sessions s where s.id = p_id and s.user_id = v_uid) then
    raise exception 'sesión no encontrada' using errcode = 'P0002';
  end if;
  update public.practice_sessions
  set finished_at = now(),
      cards = p_cards,
      first_try_correct = p_first_try_correct,
      recovered = p_recovered,
      failed = p_failed
  where id = p_id and user_id = v_uid and finished_at is null;
end;
$$;

revoke execute on function public.start_session(uuid, text, text, text, bigint) from public, anon;
grant execute on function public.start_session(uuid, text, text, text, bigint) to authenticated;
revoke execute on function public.finish_session(uuid, int, int, int, int) from public, anon;
grant execute on function public.finish_session(uuid, int, int, int, int) to authenticated;

-- 3. Cada repaso puede indicar su sesión. record_review gana p_session_id (al final, con valor
--    por defecto): se elimina la versión de 17 parámetros y se recrea.
alter table public.review_logs
  add column session_id uuid references public.practice_sessions (id) on delete set null;

drop function public.record_review(
  uuid, bigint, text, text, text, smallint, text, boolean, int,
  float8, float8, timestamptz, text, int, int, int, text
);

create function public.record_review(
  p_review_id uuid,
  p_concept_id bigint,
  p_source text,
  p_target text,
  p_mode text,
  p_rating smallint,
  p_answer text,
  p_correct boolean,
  p_ms_elapsed int,
  p_stability float8,
  p_difficulty float8,
  p_due timestamptz,
  p_phase text,
  p_step int,
  p_reps int,
  p_lapses int,
  p_activity text default 'flashcard',
  p_session_id uuid default null
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_inserted int;
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;

  if p_source is null or p_target is null or p_source = p_target then
    raise exception 'idiomas inválidos' using errcode = '22023';
  end if;
  if p_activity is distinct from 'flashcard' then
    raise exception 'actividad desconocida: %', p_activity using errcode = '22023';
  end if;
  if length(p_answer) > 200 then
    raise exception 'respuesta demasiado larga' using errcode = '22023';
  end if;
  if p_session_id is not null and not exists (
    select 1 from public.practice_sessions s where s.id = p_session_id and s.user_id = v_uid
  ) then
    raise exception 'sesión ajena o inexistente' using errcode = '42501';
  end if;
  if not exists (
       select 1 from public.lexemes l
       where l.concept_id = p_concept_id and l.lang = p_source and l.is_primary
     )
     or not exists (
       select 1 from public.lexemes l
       where l.concept_id = p_concept_id and l.lang = p_target
     ) then
    raise exception 'concepto % sin palabras en % / %', p_concept_id, p_source, p_target
      using errcode = '22023';
  end if;

  insert into public.review_logs (
    id, user_id, concept_id, source_lang, target_lang, activity,
    mode, rating, answer, correct, ms_elapsed, session_id
  )
  values (
    p_review_id, v_uid, p_concept_id, p_source, p_target, p_activity,
    p_mode, p_rating, p_answer, p_correct, p_ms_elapsed, p_session_id
  )
  on conflict (id) do nothing;

  get diagnostics v_inserted = row_count;
  if v_inserted = 0 then
    -- Reenvío legítimo solo si el log existente es de este usuario y esta tarjeta.
    if exists (
      select 1 from public.review_logs r
      where r.id = p_review_id and r.user_id = v_uid and r.concept_id = p_concept_id
    ) then
      return;
    end if;
    raise exception 'review_id ya usado' using errcode = '23505';
  end if;

  insert into public.card_states (
    user_id, concept_id, source_lang, target_lang, activity,
    stability, difficulty, due, phase, step, reps, lapses, last_rating, last_review
  )
  values (
    v_uid, p_concept_id, p_source, p_target, p_activity,
    p_stability, p_difficulty, p_due, p_phase, p_step, p_reps, p_lapses, p_rating, now()
  )
  on conflict (user_id, concept_id, source_lang, target_lang, activity) do update
  set stability = excluded.stability,
      difficulty = excluded.difficulty,
      due = excluded.due,
      phase = excluded.phase,
      step = excluded.step,
      reps = excluded.reps,
      lapses = excluded.lapses,
      last_rating = excluded.last_rating,
      last_review = excluded.last_review
  where public.card_states.reps < excluded.reps;
end;
$$;

revoke execute on function public.record_review(
  uuid, bigint, text, text, text, smallint, text, boolean, int,
  float8, float8, timestamptz, text, int, int, int, text, uuid
) from public, anon;
grant execute on function public.record_review(
  uuid, bigint, text, text, text, smallint, text, boolean, int,
  float8, float8, timestamptz, text, int, int, int, text, uuid
) to authenticated;

-- 4. Días practicados y racha.
create function public.get_practice_days(p_from date, p_to date)
returns table (day date)
language sql
stable
security invoker
set search_path = ''
as $$
  select distinct (s.finished_at at time zone p.tz)::date as day
  from public.practice_sessions s
  join public.profiles p on p.user_id = s.user_id
  where s.user_id = (select auth.uid())
    and s.finished_at is not null
    and (s.finished_at at time zone p.tz)::date between p_from and p_to
  order by 1;
$$;

create function public.get_streak(p_today date default null)
returns table (current_streak int, practiced_today boolean)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_tz text;
  v_today date;
  v_practiced boolean;
  v_start date;
  v_streak int;
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  select p.tz into v_tz from public.profiles p where p.user_id = v_uid;
  if not found then
    raise exception 'perfil no encontrado' using errcode = 'P0002';
  end if;

  v_today := coalesce(p_today, (now() at time zone v_tz)::date);

  v_practiced := exists (
    select 1 from public.practice_sessions s
    where s.user_id = v_uid and s.finished_at is not null
      and (s.finished_at at time zone v_tz)::date = v_today
  );
  v_start := case when v_practiced then v_today else v_today - 1 end;

  -- Días consecutivos desde v_start hacia atrás: (v_start - day) coincide con su posición.
  with days as (
    select distinct (s.finished_at at time zone v_tz)::date as day
    from public.practice_sessions s
    where s.user_id = v_uid and s.finished_at is not null
      and (s.finished_at at time zone v_tz)::date <= v_start
  )
  select count(*)::int into v_streak
  from (
    select d.day, row_number() over (order by d.day desc) - 1 as pos
    from days d
  ) x
  where (v_start - x.day) = x.pos;

  return query select v_streak, v_practiced;
end;
$$;

revoke execute on function public.get_practice_days(date, date) from public, anon;
grant execute on function public.get_practice_days(date, date) to authenticated;
revoke execute on function public.get_streak(date) from public, anon;
grant execute on function public.get_streak(date) to authenticated;
