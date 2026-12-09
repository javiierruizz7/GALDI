-- Revisión del Plan 1: el progreso solo se escribe a través de record_review.
-- - Sin escritura directa en card_states ni review_logs (solo lectura de lo propio).
-- - record_review pasa a security definer y valida todo lo que recibe.
-- - Un review_id ya usado por otro usuario o tarjeta da error (antes se descartaba en silencio).
-- - Un repaso que llega tarde (reps no mayor que el guardado) se registra pero no retrocede la tarjeta.

revoke insert, update, delete on public.card_states from authenticated;
revoke insert, update, delete on public.review_logs from authenticated;

-- Restricciones de tabla, por si se escribe con otros roles (p. ej. scripts de administración).
alter table public.card_states
  add constraint card_states_langs_differ check (source_lang <> target_lang),
  add constraint card_states_activity_known check (activity in ('flashcard'));
alter table public.review_logs
  add constraint review_logs_langs_differ check (source_lang <> target_lang),
  add constraint review_logs_activity_known check (activity in ('flashcard')),
  add constraint review_logs_answer_length check (length(answer) <= 200);
alter table public.profiles
  add constraint profiles_display_name_length check (length(display_name) <= 50);

create or replace function public.record_review(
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
  p_activity text default 'flashcard'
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
    mode, rating, answer, correct, ms_elapsed
  )
  values (
    p_review_id, v_uid, p_concept_id, p_source, p_target, p_activity,
    p_mode, p_rating, p_answer, p_correct, p_ms_elapsed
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
  float8, float8, timestamptz, text, int, int, int, text
) from public, anon;
grant execute on function public.record_review(
  uuid, bigint, text, text, text, smallint, text, boolean, int,
  float8, float8, timestamptz, text, int, int, int, text
) to authenticated;
