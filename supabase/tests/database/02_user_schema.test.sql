begin;
select plan(19);

select has_table('public', 'profiles', 'existe profiles');
select has_table('public', 'user_courses', 'existe user_courses');
select has_table('public', 'card_states', 'existe card_states');
select has_table('public', 'review_logs', 'existe review_logs');
select has_function('public', 'delete_my_account', 'existe delete_my_account');

-- Datos: un concepto y dos usuarios
insert into public.concepts (id, pos) overriding system value values (900101, 'noun');
select tests.create_user('aaaaaaaa-0000-0000-0000-000000000001');
select tests.create_user('bbbbbbbb-0000-0000-0000-000000000002');

-- Perfil creado automáticamente con valores por defecto
select results_eq(
  $$select base_lang, daily_goal, tz from public.profiles
    where user_id = 'aaaaaaaa-0000-0000-0000-000000000001'$$,
  $$values ('es'::text, 20, 'Europe/Madrid'::text)$$,
  'al crear usuario se crea su perfil con es / 20 / Europe/Madrid'
);

-- Progreso de A (lo escribe record_review; aquí se prepara como postgres)
insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase)
values ('aaaaaaaa-0000-0000-0000-000000000001', 900101, 'es', 'en', now(), 'learning');
insert into public.review_logs (id, user_id, concept_id, source_lang, target_lang, mode, rating, answer, correct, ms_elapsed)
values (gen_random_uuid(), 'aaaaaaaa-0000-0000-0000-000000000001', 900101, 'es', 'en', 'text', 3, 'dog', true, 1200);

select tests.as_user('aaaaaaaa-0000-0000-0000-000000000001');
select results_eq(
  'select count(*)::int from public.card_states',
  array[1],
  'A ve su propio progreso'
);
select results_eq(
  'select count(*)::int from public.review_logs',
  array[1],
  'A ve su propio repaso'
);
select lives_ok(
  $$insert into public.user_courses (user_id, source_lang, target_lang, start_level)
    values ('aaaaaaaa-0000-0000-0000-000000000001', 'es', 'en', 'A1')$$,
  'A puede apuntarse a un curso'
);
select tests.as_postgres();
select throws_ok(
  $$insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase)
    values ('aaaaaaaa-0000-0000-0000-000000000001', 900101, 'es', 'en', now(), 'banana')$$,
  '23514',
  null,
  'phase solo admite learning/review/relearning'
);

-- B no ve ni puede escribir lo de A
select tests.as_user('bbbbbbbb-0000-0000-0000-000000000002');
select results_eq(
  'select count(*)::int from public.card_states',
  array[0],
  'B no ve el progreso de A'
);
select results_eq(
  'select count(*)::int from public.review_logs',
  array[0],
  'B no ve los repasos de A'
);
select results_eq(
  'select count(*)::int from public.profiles',
  array[1],
  'B solo ve su propio perfil'
);
select throws_ok(
  $$insert into public.card_states (user_id, concept_id, source_lang, target_lang, due, phase)
    values ('aaaaaaaa-0000-0000-0000-000000000001', 900101, 'es', 'en', now(), 'learning')$$,
  '42501',
  null,
  'B no puede escribir progreso a nombre de A'
);

select tests.as_user('bbbbbbbb-0000-0000-0000-000000000002');
update public.profiles set daily_goal = 99 where user_id = 'aaaaaaaa-0000-0000-0000-000000000001';
select tests.as_postgres();
select results_eq(
  $$select daily_goal from public.profiles where user_id = 'aaaaaaaa-0000-0000-0000-000000000001'$$,
  array[20],
  'B no puede modificar el perfil de A'
);

-- El contenido no puede borrarse si hay progreso que depende de él
select tests.as_postgres();
select throws_ok(
  $$delete from public.concepts where id = 900101$$,
  '23503',
  null,
  'no se puede borrar un concepto con progreso de usuarios'
);
select has_index('public', 'review_logs', 'review_logs_concept', 'índice de review_logs por concepto');

-- A borra su cuenta: desaparece todo lo suyo
select tests.as_user('aaaaaaaa-0000-0000-0000-000000000001');
select public.delete_my_account();
select tests.as_postgres();
select results_eq(
  $$select (select count(*) from auth.users where id = 'aaaaaaaa-0000-0000-0000-000000000001')
         + (select count(*) from public.profiles where user_id = 'aaaaaaaa-0000-0000-0000-000000000001')
         + (select count(*) from public.card_states where user_id = 'aaaaaaaa-0000-0000-0000-000000000001')
         + (select count(*) from public.review_logs where user_id = 'aaaaaaaa-0000-0000-0000-000000000001')
         + (select count(*) from public.user_courses where user_id = 'aaaaaaaa-0000-0000-0000-000000000001')$$,
  array[0::bigint],
  'delete_my_account borra usuario, perfil, progreso, repasos y cursos'
);
select results_eq(
  $$select count(*)::int from auth.users where id = 'bbbbbbbb-0000-0000-0000-000000000002'$$,
  array[1],
  'borrar la cuenta de A no afecta a B'
);

select * from finish();
rollback;
