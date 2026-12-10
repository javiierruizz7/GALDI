-- Plan 3a: islas (lecciones de ~20 palabras) por tema y nivel, orden y emblema de los temas,
-- y transcripción fonética de los lexemas.

alter table public.topics
  add column sort_order int not null default 1000,
  add column icon text not null default 'generic' check (icon ~ '^[a-z_]+$');

alter table public.lexemes add column ipa text;

create table public.lessons (
  id bigint generated always as identity primary key,
  topic_id bigint not null references public.topics (id) on delete cascade,
  lang text not null references public.languages (code),
  cefr text not null check (cefr in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  ord int not null check (ord > 0),
  unique (topic_id, lang, cefr, ord)
);

create table public.lesson_concepts (
  lesson_id bigint not null references public.lessons (id) on delete cascade,
  concept_id bigint not null references public.concepts (id) on delete restrict,
  ord int not null check (ord > 0),
  primary key (lesson_id, concept_id)
);
create index lesson_concepts_concept on public.lesson_concepts (concept_id);

-- Contenido de solo lectura, como el resto.
alter table public.lessons enable row level security;
alter table public.lesson_concepts enable row level security;
revoke all on public.lessons, public.lesson_concepts from anon, authenticated;
grant select on public.lessons, public.lesson_concepts to anon, authenticated;
create policy lessons_read_authenticated on public.lessons for select to authenticated using (true);
create policy lesson_concepts_read_authenticated on public.lesson_concepts
  for select to authenticated using (true);

-- Reparte en islas las palabras de p_lang que aún no tienen isla en su tema y nivel.
-- Islas de 20; si el último trozo tiene menos de 8, se une al trozo anterior de esta misma
-- llamada o, si no lo hay, al final de la última isla existente. Las islas existentes nunca
-- se reordenan. Devuelve el número de islas creadas.
create function public.generate_lessons(p_lang text)
returns int
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  c_size constant int := 20;
  c_min constant int := 8;
  r record;
  v_pending bigint[];
  v_n int;
  v_full int;
  v_rem int;
  v_sizes int[];
  v_last_lesson bigint;
  v_next_ord int;
  v_pos int;
  v_size int;
  v_lesson bigint;
  v_created int := 0;
begin
  for r in
    select distinct ct.topic_id, m.cefr
    from public.concept_topics ct
    join public.concept_lang_meta m on m.concept_id = ct.concept_id and m.lang = p_lang
    order by ct.topic_id, m.cefr
  loop
    select array_agg(ct.concept_id order by m.freq_rank, ct.concept_id)
    into v_pending
    from public.concept_topics ct
    join public.concept_lang_meta m on m.concept_id = ct.concept_id and m.lang = p_lang
    where ct.topic_id = r.topic_id
      and m.cefr = r.cefr
      and not exists (
        select 1
        from public.lesson_concepts lc
        join public.lessons l on l.id = lc.lesson_id
        where lc.concept_id = ct.concept_id
          and l.topic_id = r.topic_id and l.lang = p_lang and l.cefr = r.cefr
      );

    v_n := coalesce(cardinality(v_pending), 0);
    continue when v_n = 0;

    select l.id into v_last_lesson
    from public.lessons l
    where l.topic_id = r.topic_id and l.lang = p_lang and l.cefr = r.cefr
    order by l.ord desc
    limit 1;

    v_full := v_n / c_size;
    v_rem := v_n % c_size;
    v_sizes := array_fill(c_size, array[v_full]);
    if v_rem >= c_min then
      v_sizes := v_sizes || v_rem;
    elsif v_rem > 0 and v_full > 0 then
      v_sizes[v_full] := c_size + v_rem;
    elsif v_rem > 0 and v_last_lesson is null then
      v_sizes := array[v_rem];
    elsif v_rem > 0 then
      -- Pocas palabras sueltas: al final de la última isla existente.
      insert into public.lesson_concepts (lesson_id, concept_id, ord)
      select v_last_lesson, v_pending[i],
             (select coalesce(max(lc.ord), 0) from public.lesson_concepts lc
              where lc.lesson_id = v_last_lesson) + i
      from generate_series(1, v_n) i;
      continue;
    end if;

    select coalesce(max(l.ord), 0) + 1 into v_next_ord
    from public.lessons l
    where l.topic_id = r.topic_id and l.lang = p_lang and l.cefr = r.cefr;

    v_pos := 0;
    foreach v_size in array v_sizes loop
      insert into public.lessons (topic_id, lang, cefr, ord)
      values (r.topic_id, p_lang, r.cefr, v_next_ord)
      returning id into v_lesson;
      insert into public.lesson_concepts (lesson_id, concept_id, ord)
      select v_lesson, v_pending[v_pos + i], i from generate_series(1, v_size) i;
      v_pos := v_pos + v_size;
      v_next_ord := v_next_ord + 1;
      v_created := v_created + 1;
    end loop;
  end loop;
  return v_created;
end;
$$;

revoke execute on function public.generate_lessons(text) from public, anon, authenticated;
