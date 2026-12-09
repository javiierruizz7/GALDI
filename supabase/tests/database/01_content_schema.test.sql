begin;
select plan(17);

-- Tablas de contenido
select has_table('public', 'languages', 'existe languages');
select has_table('public', 'concepts', 'existe concepts');
select has_table('public', 'lexemes', 'existe lexemes');
select has_table('public', 'concept_lang_meta', 'existe concept_lang_meta');
select has_table('public', 'topics', 'existe topics');
select has_table('public', 'topic_names', 'existe topic_names');
select has_table('public', 'concept_topics', 'existe concept_topics');
select has_table('public', 'examples', 'existe examples');

-- Idiomas iniciales
select results_eq(
  'select code from public.languages order by code',
  array['en', 'es'],
  'languages trae es y en'
);

-- Datos de prueba (como postgres)
insert into public.concepts (id, pos) overriding system value values (900001, 'noun');
insert into public.lexemes (concept_id, lang, text, is_primary)
values (900001, 'es', 'perro', true), (900001, 'en', 'dog', true), (900001, 'en', 'hound', false);

-- Restricciones
select throws_ok(
  $$insert into public.lexemes (concept_id, lang, text, is_primary) values (900001, 'en', 'doggy', true)$$,
  '23505',
  null,
  'solo un lexema primario por concepto e idioma'
);
select throws_ok(
  $$insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank) values (900001, 'en', 'D1', 1)$$,
  '23514',
  null,
  'cefr solo admite A1..C2'
);
select throws_ok(
  $$insert into public.concepts (pos) values ('banana')$$,
  '23514',
  null,
  'pos solo admite categorías conocidas'
);
select throws_ok(
  $$insert into public.lexemes (concept_id, lang, text) values (900001, 'xx', 'foo')$$,
  '23503',
  null,
  'lang debe existir en languages'
);

-- RLS: usuario autenticado lee pero no escribe
set local role authenticated;
set local request.jwt.claims = '{"sub": "00000000-0000-0000-0000-000000000001", "role": "authenticated"}';

select results_eq(
  'select count(*)::int from public.lexemes where concept_id = 900001',
  array[3],
  'authenticated puede leer lexemes'
);
select throws_ok(
  $$insert into public.lexemes (concept_id, lang, text) values (900001, 'en', 'pup')$$,
  '42501',
  null,
  'authenticated no puede insertar lexemes'
);

-- RLS: anónimo no ve nada
reset role;
set local role anon;
select results_eq(
  'select count(*)::int from public.lexemes',
  array[0],
  'anon no ve lexemes'
);
select results_eq(
  'select count(*)::int from public.languages',
  array[0],
  'anon no ve languages'
);

reset role;
select * from finish();
rollback;
