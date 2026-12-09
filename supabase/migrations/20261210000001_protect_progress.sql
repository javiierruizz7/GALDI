-- Revisión del Plan 1: el progreso de los usuarios no se pierde por cambios de contenido.
-- Borrar un concepto con progreso ahora falla (antes se llevaba en cascada card_states y review_logs).

alter table public.card_states
  drop constraint card_states_concept_id_fkey,
  add constraint card_states_concept_id_fkey
    foreign key (concept_id) references public.concepts (id) on delete restrict;

alter table public.review_logs
  drop constraint review_logs_concept_id_fkey,
  add constraint review_logs_concept_id_fkey
    foreign key (concept_id) references public.concepts (id) on delete restrict;

create index review_logs_concept on public.review_logs (concept_id);

-- Redundante: el índice único (concept_id, lang, text) ya cubre ese prefijo.
drop index public.lexemes_concept_lang;
