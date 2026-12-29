-- Plan 3a: @nickname único y vehículo (avatar) en el perfil.
-- display_name y reminder_time no se usaban: se eliminan.

-- Palabras reservadas. La misma lista está en lib/features/profile/domain/nickname.dart.
create function public.is_reserved_nickname(p text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select lower(p) = any (array[
    'admin', 'administrator', 'galdi', 'soporte', 'support', 'moderador', 'moderator',
    'root', 'system', 'sistema', 'staff', 'anonimo', 'anonymous', 'null'
  ]);
$$;

alter table public.profiles
  drop constraint profiles_display_name_length,
  drop column display_name,
  drop column reminder_time,
  add column nickname text,
  add column vehicle text not null default 'boat',
  add column vehicle_color text not null default 'orange',
  add constraint profiles_nickname_format check (
    nickname ~ '^[A-Za-z0-9_]{3,20}$' and not public.is_reserved_nickname(nickname)
  ),
  add constraint profiles_vehicle_known check (
    vehicle in ('boat', 'plane', 'balloon', 'submarine', 'train')
  ),
  add constraint profiles_vehicle_color_known check (
    vehicle_color in ('orange', 'teal', 'pink', 'violet', 'yellow', 'navy')
  );

create unique index profiles_nickname_lower on public.profiles (lower(nickname));

-- ¿Puede el usuario actual usar este nick? 'ok' | 'taken' | 'invalid' | 'reserved'.
-- Solo responde sí/no: no expone a quién pertenece.
create function public.nickname_available(p_nickname text)
returns text
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  if p_nickname is null or p_nickname !~ '^[A-Za-z0-9_]{3,20}$' then
    return 'invalid';
  end if;
  if public.is_reserved_nickname(p_nickname) then
    return 'reserved';
  end if;
  if exists (
    select 1 from public.profiles
    where lower(nickname) = lower(p_nickname) and user_id <> auth.uid()
  ) then
    return 'taken';
  end if;
  return 'ok';
end;
$$;

revoke execute on function public.nickname_available(text) from public, anon;
grant execute on function public.nickname_available(text) to authenticated;
