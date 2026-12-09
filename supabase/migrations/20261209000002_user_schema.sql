-- Datos de cada usuario: perfil, cursos, estado de cada tarjeta y registro de repasos.
-- RLS: cada usuario solo ve y modifica sus propias filas.

create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  base_lang text not null default 'es' references public.languages (code),
  daily_goal int not null default 20 check (daily_goal > 0),
  reminder_time time,
  tz text not null default 'Europe/Madrid'
);

create table public.user_courses (
  user_id uuid not null references auth.users (id) on delete cascade,
  source_lang text not null references public.languages (code),
  target_lang text not null references public.languages (code),
  start_level text not null default 'A1'
    check (start_level in ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')),
  created_at timestamptz not null default now(),
  primary key (user_id, source_lang, target_lang),
  check (source_lang <> target_lang)
);

create table public.card_states (
  user_id uuid not null references auth.users (id) on delete cascade,
  concept_id bigint not null references public.concepts (id) on delete cascade,
  source_lang text not null references public.languages (code),
  target_lang text not null references public.languages (code),
  activity text not null default 'flashcard',
  stability float8,
  difficulty float8,
  due timestamptz not null,
  phase text not null check (phase in ('learning', 'review', 'relearning')),
  step int,
  reps int not null default 0 check (reps >= 0),
  lapses int not null default 0 check (lapses >= 0),
  last_rating smallint check (last_rating between 1 and 4),
  last_review timestamptz,
  primary key (user_id, concept_id, source_lang, target_lang, activity)
);
create index card_states_due
  on public.card_states (user_id, source_lang, target_lang, activity, due);

create table public.review_logs (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  concept_id bigint not null references public.concepts (id) on delete cascade,
  source_lang text not null references public.languages (code),
  target_lang text not null references public.languages (code),
  activity text not null default 'flashcard',
  mode text not null check (mode in ('text', 'voice')),
  rating smallint not null check (rating between 1 and 4),
  answer text,
  correct boolean not null,
  ms_elapsed int check (ms_elapsed >= 0),
  reviewed_at timestamptz not null default now()
);
create index review_logs_user_time on public.review_logs (user_id, reviewed_at);

-- RLS: solo filas propias. review_logs no se edita (solo insertar, leer y borrar).
alter table public.profiles enable row level security;
alter table public.user_courses enable row level security;
alter table public.card_states enable row level security;
alter table public.review_logs enable row level security;

revoke all on public.profiles, public.user_courses, public.card_states, public.review_logs
  from anon, authenticated;
grant select, insert, update, delete on public.profiles, public.user_courses, public.card_states
  to authenticated;
grant select, insert, delete on public.review_logs to authenticated;

create policy profiles_own on public.profiles for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy user_courses_own on public.user_courses for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy card_states_own on public.card_states for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy review_logs_own on public.review_logs for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Perfil automático al crear un usuario (invitación o alta desde el panel).
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (user_id) values (new.id);
  return new;
end;
$$;
revoke execute on function public.handle_new_user() from public, anon, authenticated;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Borrado de la propia cuenta: elimina el usuario y, en cascada, todos sus datos.
create function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'no autenticado' using errcode = '42501';
  end if;
  delete from auth.users where id = auth.uid();
end;
$$;
revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
