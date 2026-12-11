begin;
select plan(24);

select tests.create_user('a6a6a6a6-0000-0000-0000-000000000001');
select tests.create_user('b6b6b6b6-0000-0000-0000-000000000002');

-- Columnas
select has_column('public', 'profiles', 'nickname', 'existe profiles.nickname');
select has_column('public', 'profiles', 'vehicle', 'existe profiles.vehicle');
select has_column('public', 'profiles', 'vehicle_color', 'existe profiles.vehicle_color');
select hasnt_column('public', 'profiles', 'display_name', 'ya no existe display_name');
select hasnt_column('public', 'profiles', 'reminder_time', 'ya no existe reminder_time');

-- Valores por defecto
select results_eq(
  $$select nickname, vehicle, vehicle_color from public.profiles
    where user_id = 'a6a6a6a6-0000-0000-0000-000000000001'$$,
  $$values (null::text, 'boat'::text, 'orange'::text)$$,
  'perfil nuevo: sin nick, barco naranja'
);

-- A elige nick
select tests.as_user('a6a6a6a6-0000-0000-0000-000000000001');
select lives_ok(
  $$update public.profiles set nickname = 'Marinera' where user_id = auth.uid()$$,
  'A puede ponerse el nick Marinera'
);
select is(public.nickname_available('MARINERA'), 'ok', 'el propio nick cuenta como libre para su dueño');

-- B no puede repetirlo (sin distinguir mayúsculas)
select tests.as_user('b6b6b6b6-0000-0000-0000-000000000002');
select throws_ok(
  $$update public.profiles set nickname = 'marinera' where user_id = auth.uid()$$,
  '23505', null, 'nick repetido (otra capitalización) -> único'
);
select is(public.nickname_available('MARINERA'), 'taken', 'nickname_available: ocupado');
select is(public.nickname_available('x!'), 'invalid', 'nickname_available: inválido');
select is(public.nickname_available('root'), 'reserved', 'nickname_available: reservado');
select is(public.nickname_available('nuevo_1'), 'ok', 'nickname_available: libre');

-- Formato
select throws_ok($$update public.profiles set nickname = 'ab' where user_id = auth.uid()$$,
  '23514', null, 'menos de 3 caracteres');
select throws_ok($$update public.profiles set nickname = repeat('a', 21) where user_id = auth.uid()$$,
  '23514', null, 'más de 20 caracteres');
select throws_ok($$update public.profiles set nickname = 'hola mundo' where user_id = auth.uid()$$,
  '23514', null, 'espacios no permitidos');
select throws_ok($$update public.profiles set nickname = 'ñandú' where user_id = auth.uid()$$,
  '23514', null, 'letras con tilde/ñ no permitidas');
select throws_ok($$update public.profiles set nickname = 'Admin' where user_id = auth.uid()$$,
  '23514', null, 'Admin reservado');
select throws_ok($$update public.profiles set nickname = 'GALDI' where user_id = auth.uid()$$,
  '23514', null, 'GALDI reservado');

-- Vehículo y color
select throws_ok($$update public.profiles set vehicle = 'ufo' where user_id = auth.uid()$$,
  '23514', null, 'vehículo desconocido');
select throws_ok($$update public.profiles set vehicle_color = 'black' where user_id = auth.uid()$$,
  '23514', null, 'color desconocido');
select lives_ok($$update public.profiles set vehicle = 'balloon', vehicle_color = 'teal' where user_id = auth.uid()$$,
  'B elige globo turquesa');

-- B no puede cambiar el nick de A
update public.profiles set nickname = 'robado' where user_id = 'a6a6a6a6-0000-0000-0000-000000000001';
select tests.as_postgres();
select results_eq(
  $$select nickname from public.profiles where user_id = 'a6a6a6a6-0000-0000-0000-000000000001'$$,
  array['Marinera'::text],
  'B no puede cambiar el nick de A'
);

-- anon no puede preguntar
set local role anon;
select throws_ok($$select public.nickname_available('libre')$$, '42501', null, 'anon no puede usar nickname_available');

select * from finish();
rollback;
