begin;
select plan(24);

insert into public.languages (code, name) values ('xa', 'Base test'), ('xb', 'Target test');

create function pg_temp.word(p_key text, p_source text, p_target text, p_extra jsonb default '{}')
returns jsonb language sql as $$
  select jsonb_build_object('key', p_key, 'topic', 't_one', 'cefr', 'A1', 'pos', 'noun', 'rank', 1,
    'source', p_source, 'target', p_target, 'ipa', '/x/') || p_extra;
$$;
create function pg_temp.load(variadic p_words jsonb[]) returns int language sql as $$
  select public.import_content('xa', 'xb', jsonb_build_object(
    'topics', '[{"slug": "t_one", "sort": 5, "source": "Uno", "target": "One"},
                {"slug": "t_two", "sort": 6, "source": "Dos", "target": "Two"}]'::jsonb,
    'words', to_jsonb(p_words)));
$$;
create function pg_temp.id(p_key text) returns bigint language sql as $$
  select id from public.concepts where key = p_key;
$$;

-- Palabra de muestra previa, sin clave y con progreso
insert into public.concepts (id, pos) overriding system value values (951501, 'noun');
insert into public.concept_lang_meta (concept_id, lang, cefr, freq_rank) values (951501, 'xb', 'A1', 9);
insert into public.lexemes (concept_id, lang, text, is_primary)
values (951501, 'xa', 'el perro', true), (951501, 'xb', 'dog', true), (951501, 'xb', 'doggy', false);
select tests.create_user('a1500000-0000-0000-0000-000000000001');
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase)
values ('a1500000-0000-0000-0000-000000000001', 951501, 'xa', 'xb', now(), 'review');

select is(pg_temp.load(
  pg_temp.word('dog.noun', 'el perro', 'dog', '{"alts": ["hound"], "example_source": "Tengo un perro.", "example_target": "I have a dog."}'),
  pg_temp.word('bank.noun', 'el banco', 'bank', '{"hint": "dinero", "rank": 2}')
), 1, 'una palabra nueva; la de muestra se adopta');
select is(pg_temp.id('dog.noun'), 951501::bigint, 'la palabra de muestra recibe la clave');
select results_eq(
  $$select text, is_primary from public.lexemes where concept_id = 951501 and lang = 'xb' order by text$$,
  $$values ('dog', true), ('hound', false)$$, 'las respuestas aceptadas son las del contenido'
);
select results_eq(
  $$select hint from public.lexemes where concept_id = pg_temp.id('bank.noun') and lang = 'xa'$$,
  array['dinero'], 'guarda la pista'
);
select is((select count(*)::int from public.examples where concept_id = 951501), 2, 'ejemplo en los dos idiomas');
select results_eq(
  $$select tn.name from public.topic_names tn join public.topics t on t.id = tn.topic_id
    where t.slug = 't_one' order by tn.lang$$, array['Uno', 'One'], 'tema con sus nombres'
);
select is((select count(*)::int from public.lessons l join public.lesson_concepts lc on lc.lesson_id = l.id
  where l.lang = 'xb'), 2, 'cada palabra en su isla');

-- Repetir con una corrección
select is(pg_temp.load(
  pg_temp.word('dog.noun', 'el can', 'dog', '{"rank": 7}'),
  pg_temp.word('bank.noun', 'el banco', 'bank', '{"hint": "dinero", "rank": 2}')
), 0, 'volver a cargar no crea nada');
select is((select count(*)::int from public.concepts where key in ('dog.noun', 'bank.noun')), 2, 'sin duplicados');
select results_eq(
  $$select text from public.lexemes where concept_id = 951501 and lang = 'xa' and is_primary$$,
  array['el can'], 'la corrección actualiza la palabra'
);
select is((select count(*)::int from public.lexemes where concept_id = 951501), 2, 'sin formas antiguas');
select is((select count(*)::int from public.examples where concept_id = 951501), 0, 'ejemplo retirado');
select is((select freq_rank from public.concept_lang_meta where concept_id = 951501), 7, 'orden actualizado');
select is((select count(*)::int from public.card_states where concept_id = 951501), 1, 'el progreso se conserva');

-- Cambio de tema y de nivel; una palabra ausente no se borra
select pg_temp.load(pg_temp.word('dog.noun', 'el can', 'dog', '{"topic": "t_two", "cefr": "A2"}'));
select results_eq(
  $$select t.slug, l.cefr from public.lesson_concepts lc join public.lessons l on l.id = lc.lesson_id
    join public.topics t on t.id = l.topic_id where lc.concept_id = 951501$$,
  $$values ('t_two', 'A2')$$, 'al cambiar de tema o nivel cambia de isla'
);
select pg_temp.load(pg_temp.word('bank.noun', 'el banco', 'bank', '{"topic": "t_two", "cefr": "A2"}'));
select is((select count(*)::int from public.lessons l where l.lang = 'xb'
  and not exists (select 1 from public.lesson_concepts lc where lc.lesson_id = l.id)), 0, 'no quedan islas vacías');
select ok(pg_temp.id('bank.noun') is not null, 'lo que no viene en la carga no se borra');

-- Registro (formal, informal o neutro) de cada respuesta
select pg_temp.load(pg_temp.word('until.conjunction', 'hasta que', 'until',
  '{"pos": "conjunction", "rank": 3, "alts": ["till"], "registers": ["neutral", "informal"]}'));
select results_eq(
  $$select text, register from public.lexemes
    where concept_id = pg_temp.id('until.conjunction') and lang = 'xb' order by id$$,
  $$values ('until', 'neutral'), ('till', 'informal')$$, 'guarda el registro de cada respuesta'
);
select throws_ok(
  $$update public.lexemes set register = 'x' where concept_id = pg_temp.id('until.conjunction')$$,
  '23514', null, 'solo registros conocidos'
);
create temp table ids as select pg_temp.id('until.conjunction') as until, pg_temp.id('dog.noun') as dog;
grant select on ids to authenticated;

select tests.as_user('a1500000-0000-0000-0000-000000000001');
select throws_ok($$select public.import_content('xa', 'xb', '{}')$$, '42501', null, 'los clientes no pueden cargar');

select results_eq(
  $$select accepted, registers from public.build_practice('xa', 'xb', 10, p_pos => array['conjunction'])$$,
  $$values (array['until', 'till'], array['neutral', 'informal'])$$, 'la tarjeta lleva el registro de cada respuesta'
);
select results_eq(
  $$select registers from public.build_practice('xa', 'xb', 10, p_pos => array['noun'])
    where concept_id = (select dog from ids)$$,
  $$values (null::text[])$$, 'sin registro, nada'
);
select results_eq(
  $$select registers from public.build_session('xa', 'xb', 10, p_pos => array['conjunction'])$$,
  $$values (array['neutral', 'informal'])$$, 'también en el repaso'
);
select results_eq(
  $$select answer, register from public.search_vocabulary('xa', 'xb', 'hasta que')$$,
  $$values ('until', 'neutral')$$, 'y en el diccionario'
);

select * from finish();
rollback;
