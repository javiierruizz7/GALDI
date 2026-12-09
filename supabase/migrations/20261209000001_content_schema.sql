-- Contenido multi-idioma: conceptos (significados) y sus palabras en cada idioma.
-- Solo lectura para usuarios autenticados; el contenido se carga con migraciones/seed.

create table public.languages (
  code text primary key check (code ~ '^[a-z]{2}$'),
  name text not null
);

create table public.concepts (
  id bigint generated always as identity primary key,
  pos text not null check (pos in (
    'noun', 'verb', 'adjective', 'adverb', 'preposition', 'pronoun',
    'conjunction', 'determiner', 'interjection', 'phrase', 'number'
  )),
  image_url text
);

create table public.lexemes (
  id bigint generated always as identity primary key,
  concept_id bigint not null references public.concepts (id) on delete cascade,
  lang text not null references public.languages (code),
  text text not null check (length(trim(text)) > 0),
  is_primary boolean not null default false,
  hint text,
  unique (concept_id, lang, text)
);
create unique index lexemes_one_primary
  on public.lexemes (concept_id, lang) where is_primary;
create index lexemes_concept_lang on public.lexemes (concept_id, lang);

create table public.concept_lang_meta (
  concept_id bigint not null references public.concepts (id) on delete cascade,
  lang text not null references public.languages (code),
  cefr text not null check (cefr in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  freq_rank int not null check (freq_rank > 0),
  primary key (concept_id, lang)
);
create index concept_lang_meta_lang_cefr_rank
  on public.concept_lang_meta (lang, cefr, freq_rank);

create table public.topics (
  id bigint generated always as identity primary key,
  slug text not null unique check (slug ~ '^[a-z0-9_]+$')
);

create table public.topic_names (
  topic_id bigint not null references public.topics (id) on delete cascade,
  lang text not null references public.languages (code),
  name text not null,
  primary key (topic_id, lang)
);

create table public.concept_topics (
  concept_id bigint not null references public.concepts (id) on delete cascade,
  topic_id bigint not null references public.topics (id) on delete cascade,
  primary key (concept_id, topic_id)
);
create index concept_topics_topic on public.concept_topics (topic_id);

create table public.examples (
  id bigint generated always as identity primary key,
  concept_id bigint not null references public.concepts (id) on delete cascade,
  lang text not null references public.languages (code),
  text text not null,
  group_id uuid not null,
  unique (group_id, lang)
);
create index examples_concept_lang on public.examples (concept_id, lang);

insert into public.languages (code, name) values ('es', 'Español'), ('en', 'English');

-- Permisos: lectura vía RLS solo para autenticados; nadie escribe desde el cliente.
do $$
declare
  t text;
begin
  foreach t in array array[
    'languages', 'concepts', 'lexemes', 'concept_lang_meta',
    'topics', 'topic_names', 'concept_topics', 'examples'
  ] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select on public.%I to anon, authenticated', t);
    execute format(
      'create policy %I on public.%I for select to authenticated using (true)',
      t || '_read_authenticated', t
    );
  end loop;
end;
$$;
