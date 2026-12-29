-- Funciones auxiliares para los tests pgTAP. Se ejecuta antes que el resto
-- (orden alfabético) y NO hace rollback, para que los demás ficheros las usen.
-- Solo existe en la base de datos local de pruebas: no es una migración.

create schema if not exists tests;

-- Crea (si no existe) un usuario en auth.users y devuelve su id.
create or replace function tests.create_user(p_id uuid, p_email text default null)
returns uuid
language sql
security definer  -- para poder llamarla también mientras se actúa como otro usuario
as $$
  insert into auth.users (id, email, aud, role, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
  values (
    p_id,
    coalesce(p_email, p_id::text || '@test.local'),
    'authenticated', 'authenticated', '{}'::jsonb, '{}'::jsonb, now(), now()
  )
  on conflict (id) do nothing;
  select p_id;
$$;

-- Actúa como el usuario autenticado p_id durante el resto de la transacción.
create or replace function tests.as_user(p_id uuid)
returns void
language plpgsql
as $$
begin
  perform tests.create_user(p_id);
  perform set_config('request.jwt.claims',
    json_build_object('sub', p_id, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end;
$$;

-- Vuelve a actuar como postgres (superusuario de los tests).
create or replace function tests.as_postgres()
returns void
language plpgsql
as $$
begin
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', '', true);
end;
$$;

-- Guarda p_n repasos de la sesión p_session (para el tope de XP).
create or replace function tests.log_reviews(p_user uuid, p_session uuid, p_n int)
returns void
language sql
as $$
  insert into public.review_logs (id, user_id, concept_id, source_lang, target_lang,
    mode, rating, correct, session_id)
  select gen_random_uuid(), p_user, c.id, 'es', 'en', 'text', 3, true, p_session
  from (select distinct concept_id as id from public.lesson_concepts order by 1 limit p_n) c;
$$;

-- Solo para usuarios autenticados de prueba; nunca para anon.
grant usage on schema tests to authenticated;
revoke execute on all functions in schema tests from public, anon;
grant execute on all functions in schema tests to authenticated;

select plan(1);
select has_function('tests', 'as_user', array['uuid'], 'helpers instalados');
select * from finish();
