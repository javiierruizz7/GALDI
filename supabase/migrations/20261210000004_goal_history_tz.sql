-- Revisión del Plan 1 (racha):
-- - Historial de objetivos diarios: cada día se juzga con el objetivo vigente ese día,
--   así cambiar el objetivo no rompe ni resucita rachas pasadas.
-- - profiles.tz solo admite zonas horarias reales (una inválida rompía la racha).

create table public.daily_goal_history (
  user_id uuid not null references auth.users (id) on delete cascade,
  valid_from date not null,
  goal int not null check (goal > 0),
  primary key (user_id, valid_from)
);

alter table public.daily_goal_history enable row level security;
revoke all on public.daily_goal_history from anon, authenticated;
grant select on public.daily_goal_history to authenticated;
create policy daily_goal_history_own on public.daily_goal_history for select to authenticated
  using (user_id = (select auth.uid()));

-- Registra el objetivo: al crear el perfil, vigente "desde siempre"; al cambiarlo, desde hoy (fecha local).
create function public.record_daily_goal()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.daily_goal_history (user_id, valid_from, goal)
  values (
    new.user_id,
    case when tg_op = 'INSERT' then date '1970-01-01' else (now() at time zone new.tz)::date end,
    new.daily_goal
  )
  on conflict (user_id, valid_from) do update set goal = excluded.goal;
  return new;
end;
$$;
revoke execute on function public.record_daily_goal() from public, anon, authenticated;

create trigger profiles_record_daily_goal_insert
  after insert on public.profiles
  for each row execute function public.record_daily_goal();
create trigger profiles_record_daily_goal_update
  after update of daily_goal on public.profiles
  for each row when (new.daily_goal is distinct from old.daily_goal)
  execute function public.record_daily_goal();

-- Perfiles existentes: su objetivo actual pasa a ser el vigente desde siempre.
insert into public.daily_goal_history (user_id, valid_from, goal)
select user_id, date '1970-01-01', daily_goal from public.profiles
on conflict do nothing;

-- Zona horaria válida.
create function public.validate_profile_tz()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not exists (select 1 from pg_catalog.pg_timezone_names where name = new.tz) then
    raise exception 'zona horaria desconocida: %', new.tz using errcode = '22023';
  end if;
  return new;
end;
$$;
revoke execute on function public.validate_profile_tz() from public, anon, authenticated;

create trigger profiles_validate_tz
  before insert or update of tz on public.profiles
  for each row execute function public.validate_profile_tz();

-- Racha con el objetivo de cada día.
create or replace function public.get_streak(p_today date default null)
returns table (current_streak int, today_count int, daily_goal int)
language plpgsql
stable
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_tz text;
  v_goal int;
  v_today date;
  v_today_goal int;
  v_today_count int;
  v_start date;
  v_streak int;
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;

  select p.tz, p.daily_goal into v_tz, v_goal
  from public.profiles p
  where p.user_id = v_uid;
  if not found then
    raise exception 'perfil no encontrado' using errcode = 'P0002';
  end if;

  v_today := coalesce(p_today, (now() at time zone v_tz)::date);

  select coalesce((
    select g.goal from public.daily_goal_history g
    where g.user_id = v_uid and g.valid_from <= v_today
    order by g.valid_from desc
    limit 1
  ), v_goal) into v_today_goal;

  select coalesce(max(d.cards), 0) into v_today_count
  from public.daily_progress d
  where d.user_id = v_uid and d.day = v_today;

  v_start := case when v_today_count >= v_today_goal then v_today else v_today - 1 end;

  -- Días cumplidos (cada uno con su objetivo) desde v_start hacia atrás; mientras sean
  -- consecutivos, (v_start - day) coincide con su posición (0, 1, 2...).
  select count(*)::int into v_streak
  from (
    select d.day, row_number() over (order by d.day desc) - 1 as pos
    from public.daily_progress d
    cross join lateral (
      select coalesce((
        select g.goal from public.daily_goal_history g
        where g.user_id = v_uid and g.valid_from <= d.day
        order by g.valid_from desc
        limit 1
      ), v_goal) as goal
    ) day_goal
    where d.user_id = v_uid and d.day <= v_start and d.cards >= day_goal.goal
  ) met
  where (v_start - met.day) = met.pos;

  return query select v_streak, v_today_count, v_goal;
end;
$$;
