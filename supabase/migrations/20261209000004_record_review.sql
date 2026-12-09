-- Guarda un repaso del usuario actual de forma idempotente.
-- La app calcula el nuevo estado FSRS y genera p_review_id (uuid) una sola vez por respuesta:
-- si la red falla y reenvía, el mismo id no duplica el log ni vuelve a avanzar la tarjeta.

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
  p_activity text default 'flashcard'
)
returns void
language plpgsql
volatile
security invoker
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_inserted int;
begin
  if v_uid is null then
    raise exception 'no autenticado' using errcode = '42501';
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
    return;  -- reenvío del mismo repaso: ya estaba aplicado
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
      last_review = excluded.last_review;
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
