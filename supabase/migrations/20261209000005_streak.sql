-- Progreso diario y racha, con los días contados en la zona horaria del perfil.

-- Repasos por día (hora local del usuario). security_invoker: aplica la RLS de quien consulta.
create view public.daily_progress
with (security_invoker = true)
as
select
  r.user_id,
  (r.reviewed_at at time zone p.tz)::date as day,
  count(*)::int as cards,
  (count(*) filter (where r.correct))::int as correct
from public.review_logs r
join public.profiles p on p.user_id = r.user_id
group by r.user_id, (r.reviewed_at at time zone p.tz)::date;

revoke all on public.daily_progress from anon, authenticated;
grant select on public.daily_progress to authenticated;

-- Racha actual = días consecutivos con cards >= daily_goal, contando hacia atrás desde hoy
-- si hoy ya está cumplido, o desde ayer si no (un día a medias no rompe la racha).
-- p_today permite fijar el "hoy" (tests); por defecto es la fecha actual en la tz del perfil.
create function public.get_streak(p_today date default null)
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

  select coalesce(max(d.cards), 0) into v_today_count
  from public.daily_progress d
  where d.user_id = v_uid and d.day = v_today;

  v_start := case when v_today_count >= v_goal then v_today else v_today - 1 end;

  -- Días cumplidos desde v_start hacia atrás; mientras sean consecutivos,
  -- (v_start - day) coincide con su posición (0, 1, 2...).
  select count(*)::int into v_streak
  from (
    select d.day, row_number() over (order by d.day desc) - 1 as pos
    from public.daily_progress d
    where d.user_id = v_uid and d.day <= v_start and d.cards >= v_goal
  ) met
  where (v_start - met.day) = met.pos;

  return query select v_streak, v_today_count, v_goal;
end;
$$;

revoke execute on function public.get_streak(date) from public, anon;
grant execute on function public.get_streak(date) to authenticated;
