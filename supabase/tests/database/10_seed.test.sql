-- El vocabulario de muestra (supabase/seed.sql) se carga con `supabase db reset`.
begin;
select plan(8);

select ok(
  (select count(*) from public.concept_lang_meta where lang = 'en') >= 130,
  'al menos 130 palabras de inglés'
);
select is(
  (select count(*)::int from public.concept_lang_meta m
   where m.lang = 'en' and (
     not exists (select 1 from public.lexemes l where l.concept_id = m.concept_id and l.lang = 'es' and l.is_primary)
     or not exists (select 1 from public.lexemes l where l.concept_id = m.concept_id and l.lang = 'en' and l.is_primary)
   )),
  0, 'cada palabra tiene su forma principal en español e inglés'
);
select is(
  (select count(*)::int from public.lexemes l
   join public.concept_lang_meta m on m.concept_id = l.concept_id and m.lang = 'en'
   where l.lang = 'en' and l.is_primary and (l.ipa is null or l.ipa !~ '^/.+/$')),
  0, 'cada palabra principal en inglés tiene fonética entre barras'
);
select results_eq(
  $$select slug, icon from public.topics
    where slug in ('family', 'food', 'clothes', 'home', 'school', 'travel') order by sort_order$$,
  $$values ('family'::text, 'family'::text), ('food', 'food'), ('clothes', 'clothes'),
           ('home', 'home'), ('school', 'school'), ('travel', 'travel')$$,
  'seis temas con su orden y emblema'
);
select is(
  (select count(*)::int from public.topic_names tn join public.topics t on t.id = tn.topic_id
   where t.slug in ('family', 'food', 'clothes', 'home', 'school', 'travel') and tn.lang in ('es', 'en')),
  12, 'cada tema tiene nombre en español e inglés'
);
select results_eq(
  $$select t.slug, l.cefr, array_agg(n order by l.ord)
    from public.lessons l
    join public.topics t on t.id = l.topic_id
    join lateral (select count(*)::int n from public.lesson_concepts lc where lc.lesson_id = l.id) c on true
    where l.lang = 'en' and t.slug in ('family', 'food', 'clothes', 'home', 'school', 'travel')
    group by t.slug, l.cefr
    order by t.slug, l.cefr$$,
  $$values ('clothes'::text, 'A2'::text, array[10]), ('family', 'A1', array[25]),
           ('food', 'A1', array[20, 10]), ('food', 'A2', array[22]), ('home', 'A1', array[12]),
           ('school', 'A2', array[21]), ('travel', 'A2', array[12])$$,
  'islas del vocabulario de muestra'
);
select is(
  (select count(*)::int from public.concept_lang_meta m
   where m.lang = 'en' and not exists (select 1 from public.lesson_concepts lc where lc.concept_id = m.concept_id)),
  0, 'ninguna palabra sin isla'
);
select ok(
  (select count(distinct x.concept_id) from public.examples x where x.lang = 'es') * 3
    >= (select count(*) from public.concept_lang_meta where lang = 'en'),
  'al menos una de cada tres palabras tiene ejemplo'
);

select * from finish();
rollback;
