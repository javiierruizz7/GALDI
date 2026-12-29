-- Plan 3b (revisión): el tope de XP de una sesión sale de los repasos guardados
-- en el servidor, no de p_cards (que lo manda el cliente).

create or replace function public.finish_session(
  p_id uuid,
  p_cards int,
  p_first_try_correct int,
  p_recovered int,
  p_failed int,
  p_xp int default 0,
  p_best_combo int default 0,
  p_mode text default null
)
returns table (code text)
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_logged int;
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  if not exists (select 1 from public.practice_sessions s where s.id = p_id and s.user_id = v_uid) then
    raise exception 'sesión no encontrada' using errcode = 'P0002';
  end if;
  -- Tope de XP según los repasos guardados de verdad en esta sesión (máximo
  -- posible por tarjeta: 30 con combo ×3 + 5 de palabra nueva < 45).
  select count(*)::int into v_logged
  from public.review_logs r
  where r.session_id = p_id and r.user_id = v_uid;
  update public.practice_sessions
  set finished_at = now(),
      cards = p_cards,
      first_try_correct = p_first_try_correct,
      recovered = p_recovered,
      failed = p_failed,
      xp = least(greatest(coalesce(p_xp, 0), 0), v_logged * 45),
      best_combo = greatest(coalesce(p_best_combo, 0), 0),
      mode = p_mode
  where id = p_id and user_id = v_uid and finished_at is null;
  -- Ya estaba terminada: nada nuevo.
  if not found then
    return;
  end if;
  return query select a from public.award_achievements(v_uid, coalesce(p_best_combo, 0)) a;
end;
$$;
