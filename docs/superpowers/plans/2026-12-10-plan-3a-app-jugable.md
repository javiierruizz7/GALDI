# Plan 3a — App jugable «El viaje» · Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Una app web móvil usable a diario: invitación → primera vez (@nick, vehículo, nivel, micro, tutorial) → mapa de mares/archipiélagos/islas → lecciones y repaso con tarjeta-postal por voz o texto y reintento de fallos → diario de viaje, racha, Progreso y Perfil; publicada en GitHub Pages.

**Architecture:** La base de datos (Supabase/Postgres) gana nickname/vehículo, sesiones, lecciones e islas y RPC de mapa; todo cambio en migraciones nuevas con pgTAP. La app Flutter usa Riverpod (inyección y estado), go_router, repositorios finos sobre `supabase_flutter`, y la lógica de juego en Dart puro con TDD (`SessionQueue`, `SessionEngine`, fase de isla, validación de nick). Las ilustraciones son piezas SVG planas combinadas por código.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13 · very_good_analysis 11 · fsrs 2.0.1 · supabase_flutter · flutter_riverpod · go_router · flutter_svg · speech_to_text · flutter_tts · shared_preferences · Supabase CLI 3.5 (pgTAP).

**Spec:** `docs/superpowers/specs/2026-12-10-plan-3-app-design.md` (manda sobre `2026-12-09-app-idiomas-design.md` donde se contradicen).

## Global Constraints

- Normas de `CLAUDE.md`: TDD; antes de cada commit `flutter test`, `flutter analyze` y, si se toca `supabase/`, `npx supabase test db`; `flutter build web` al cerrar cada tarea de app. Conventional Commits en español con la línea `Co-Authored-By` del sistema. Rama `feat/plan-3-app`. Sin push ni PR sin permiso.
- Permiso concedido (2026-12-10) para **reescribir** `05_streak.test.sql`, las aserciones de `daily_goal` de `02_user_schema.test.sql` y los tests de `grading_test.dart` afectados por «solo cuenta el primer intento». Ningún otro test existente se borra, salta ni debilita.
- Migraciones existentes **no se editan**; cada tarea de BD añade `supabase/migrations/2026121100000N_<nombre>.sql`.
- Toda función nueva: `set search_path = ''`, `security invoker` salvo que se diga `security definer`; `revoke ... from public, anon` y `grant execute ... to authenticated` solo si el cliente la usa.
- Idiomas del curso en 3a: base `es`, objetivo `en`, actividad `'flashcard'`.
- Paleta (tema claro): océano `#0F4C81`, océano oscuro `#0A2C4A`, turquesa `#2BB3C0`, sol `#FFC93C`, sol sombra `#D99A12`, naranja `#FF8A3D`, naranja fuerte `#E8590C`, verde sello `#1F9486`, arena `#FFE9A8`, papel `#FFFAF0`, fondo `#EAF3FA`. Tema oscuro: fondo `#0A1F33`, superficies `#12314F`, mismos acentos.
- Nickname: regex `^[A-Za-z0-9_]{3,20}$`, único sin distinguir mayúsculas. Reservados (idénticos en SQL y Dart): `admin, administrator, galdi, soporte, support, moderador, moderator, root, system, sistema, staff, anonimo, anonymous, null`.
- Vehículos: `boat, plane, balloon, submarine, train` (libres al inicio: `boat, plane, balloon`). Colores: `orange, teal, pink, violet, yellow, navy`.
- Isla = 20 palabras; el último trozo de un tema×nivel con < 8 se une al anterior. Reintento: la palabra fallada vuelve tras 3 tarjetas; como máximo un reintento. Solo el primer intento va a FSRS. Dominada = fase `review` y `stability >= 21`.
- Textos de la UI en español, tuteo. Repo público: sin correos, nombres reales ni rutas locales.

## Review Focus

1. **Recargar o cerrar la pestaña a mitad de sesión** → lo respondido queda guardado, la sesión no cuenta para la racha y al volver el mapa refleja lo respondido (Task 13: test de `SessionEngine` que verifica que cada respuesta se registra en `next()` sin esperar al final).
2. **Navegador sin reconocimiento de voz (Firefox) o micrófono denegado** → la app no se bloquea: el onboarding lo explica y el modo por defecto pasa a texto; en la tarjeta, el botón de micro se sustituye por el campo de texto (Task 14: widget test con `SpeechInput` que devuelve `Unavailable`).
3. **Isla sin nada que practicar** (todo visto y nada vencido) o repaso del día vacío → mensaje «Nada que repasar ahora» con botón de volver, nunca una sesión vacía ni un error (Task 13 y Task 12: test con lista vacía).
4. **Dos usuarios eligiendo el mismo nick a la vez** o un nick que difiere solo en mayúsculas → el segundo recibe «ocupado» al guardar aunque la comprobación previa dijera libre (Task 1: pgTAP de índice único; Task 10: test que mapea el error 23505 a `NicknameStatus.taken`; Task 16: test de onboarding).
5. **Cambio de día con la zona horaria del perfil** (sesión terminada a las 00:30 en Madrid) → cuenta para el día local correcto en racha y calendario (Task 3: pgTAP con `finished_at` a las 23:30 UTC).

---

## Mapa de ficheros

```
supabase/migrations/20261211000001_nickname_vehicle.sql
supabase/migrations/20261211000002_lessons.sql
supabase/migrations/20261211000003_sessions_streak.sql
supabase/migrations/20261211000004_map_sessions_rpc.sql
supabase/seed.sql                                  vocabulario de muestra
supabase/tests/database/06_nickname.test.sql · 07_lessons.test.sql · 08_sessions.test.sql · 09_map.test.sql · 10_seed.test.sql
lib/main.dart · lib/app.dart
lib/core/{config.dart, supabase_providers.dart, router.dart, prefs.dart}
lib/core/theme/{palette.dart, app_theme.dart}
lib/core/art/{island_art.dart, vehicle_art.dart, sea_style.dart, postcard_art.dart}
lib/features/flashcards/domain/grading.dart        (modificar)
lib/features/profile/domain/{nickname.dart, vehicle.dart, profile.dart}
lib/features/profile/data/profile_repository.dart
lib/features/profile/presentation/profile_screen.dart
lib/features/auth/data/auth_repository.dart
lib/features/auth/presentation/{login_screen.dart, set_password_screen.dart, forgot_password_screen.dart}
lib/features/onboarding/presentation/{onboarding_flow.dart, nickname_step.dart, level_step.dart, mic_step.dart, tutorial_step.dart}
lib/features/map/domain/{island.dart, island_phase.dart, world_map.dart}
lib/features/map/data/map_repository.dart
lib/features/map/presentation/{map_screen.dart, sea_section.dart, island_sheet.dart, compass_sheet.dart, practice_settings_sheet.dart}
lib/features/session/domain/{session_card.dart, session_queue.dart, session_engine.dart, session_summary.dart}
lib/features/session/data/{session_repository.dart, speech_input.dart, speaker.dart}
lib/features/session/presentation/{session_screen.dart, postcard.dart, answer_area.dart, reveal_panel.dart, journal_screen.dart}
lib/features/progress/presentation/progress_screen.dart
.github/workflows/{ci.yml (modificar), deploy.yml, keep-alive.yml}
docs/despliegue.md
```

---

### Task 1: BD — nickname y vehículo

**Files:**
- Create: `supabase/migrations/20261211000001_nickname_vehicle.sql`, `supabase/tests/database/06_nickname.test.sql`
- Modify: `supabase/tests/database/02_user_schema.test.sql` (solo las aserciones que leen `daily_goal`, ver Task 3; aquí ninguna)

**Interfaces:**
- Produces: columnas `profiles.nickname text null`, `profiles.vehicle text not null default 'boat'`, `profiles.vehicle_color text not null default 'orange'`; función `public.is_reserved_nickname(p text) returns boolean` (immutable, interna); RPC `public.nickname_available(p_nickname text) returns text` con valores `'ok' | 'taken' | 'invalid' | 'reserved'` (security definer; el nick actual del propio usuario devuelve `'ok'`). Se eliminan `profiles.display_name` (y su check) y `profiles.reminder_time`.

- [ ] **Step 1: Write the failing test** `06_nickname.test.sql` (patrón de `000_helpers`: `tests.create_user`, `tests.as_user`, `tests.as_postgres`). Casos:
  - `update profiles set nickname='Marinera'` propio → ok; luego otro usuario con `'marinera'` → `throws_ok(..., '23505')`.
  - `'ab'`, `'a'*21`, `'hola mundo'`, `'ñandú'` → `throws_ok(..., '23514')`.
  - `'Admin'`, `'GALDI'` → `23514`.
  - `nickname_available('MARINERA')` como B → `'taken'`; como A (dueño) → `'ok'`; `'x!'` → `'invalid'`; `'root'` → `'reserved'`; `'nuevo_1'` → `'ok'`.
  - `vehicle='ufo'` → `23514`; `vehicle_color='black'` → `23514`; por defecto `('boat','orange')`.
  - A no puede cambiar el nick de B (0 filas afectadas: `results_eq` del nick de B sin cambios).
  - `has_column('profiles','display_name')` → `hasnt_column`; `hasnt_column('profiles','reminder_time')`.
- [ ] **Step 2:** `npx supabase test db` → FAIL en 06.
- [ ] **Step 3: Implement** la migración: checks `profiles_nickname_format` (`nickname ~ '^[A-Za-z0-9_]{3,20}$' and not public.is_reserved_nickname(nickname)`), índice único `profiles_nickname_lower on profiles (lower(nickname))`, checks de vehículo y color con las listas de Global Constraints, `drop column display_name, reminder_time`.
- [ ] **Step 4:** `npx supabase test db` → todo PASS (incluidos 00–05).
- [ ] **Step 5: Commit** `feat(db): nickname único y vehículo en el perfil`

### Task 2: BD — lecciones (islas), emblema y orden de temas, fonética

**Files:**
- Create: `supabase/migrations/20261211000002_lessons.sql`, `supabase/tests/database/07_lessons.test.sql`

**Interfaces:**
- Produces: `topics.sort_order int not null default 1000`, `topics.icon text not null default 'generic'` (check `^[a-z_]+$`); `lexemes.ipa text null`; tablas `lessons(id bigint identity pk, topic_id bigint fk→topics, lang text fk→languages, cefr text check A1..C2, ord int > 0, unique(topic_id, lang, cefr, ord))` y `lesson_concepts(lesson_id bigint fk→lessons on delete cascade, concept_id bigint fk→concepts on delete restrict, ord int > 0, pk(lesson_id, concept_id))`, contenido de solo lectura para `authenticated` como el resto (RLS + grant select). Función `public.generate_lessons(p_lang text) returns int` (security definer, sin execute para public/anon/authenticated) que devuelve el nº de lecciones creadas.

- [ ] **Step 1: Write the failing test** `07_lessons.test.sql` con idioma ficticio `xb` y tema `t_lx`, conceptos con `freq_rank` 1..N en `A1`:
  - 45 conceptos → `generate_lessons('xb')` = 2; tamaños por `ord` = `{20,25}`; la lección 1 contiene los `freq_rank` 1..20.
  - Segunda llamada sin cambios → 0 y mismas lecciones.
  - Con 50 conceptos (otro tema) → `{20,20,10}`; añadir 3 conceptos (`freq_rank` 51..53) y regenerar → 0 creadas, tamaños `{20,20,13}`; añadir 25 más (54..78) → 1 creada, tamaños `{20,20,13,25}`.
  - Tema con 5 conceptos → una lección de 5.
  - Un concepto en dos temas aparece en una lección de cada tema.
  - Lecciones separadas por nivel: 10 en A1 y 10 en A2 del mismo tema → 2 lecciones.
  - `authenticated` lee `lessons` y `lesson_concepts`; no puede insertar (`42501`); no puede ejecutar `generate_lessons` (`42501`).
- [ ] **Step 2:** `npx supabase test db` → FAIL en 07.
- [ ] **Step 3: Implement** la migración. Algoritmo de `generate_lessons`, por cada (tema, cefr) de `concept_lang_meta.lang = p_lang`:
  1. Pendientes = conceptos del tema y nivel sin fila en `lesson_concepts` de una lección de ese (tema, lang, cefr), ordenados por `freq_rank, concept_id`.
  2. Trocear en grupos de 20. Si el último grupo tiene < 8: si hay un grupo anterior creado en esta misma llamada, se une a él; si no y existe una lección previa de ese (tema, lang, cefr), se añaden al final de la última; si no, se crea la lección pequeña.
  3. Nuevas lecciones con `ord` = máximo existente + 1…; `lesson_concepts.ord` consecutivo dentro de la lección.
- [ ] **Step 4:** `npx supabase test db` → PASS.
- [ ] **Step 5: Commit** `feat(db): islas (lecciones) de 20 palabras por tema y nivel`

### Task 3: BD — sesiones y racha sin objetivo diario

**Files:**
- Create: `supabase/migrations/20261211000003_sessions_streak.sql`, `supabase/tests/database/08_sessions.test.sql`
- Rewrite: `supabase/tests/database/05_streak.test.sql`
- Modify: `supabase/tests/database/02_user_schema.test.sql` (quitar `daily_goal` de las aserciones de perfil por defecto y el caso `daily_goal = 99`; sustituirlo por el mismo caso con `tz`), `supabase/tests/database/04_record_review.test.sql` solo si llama a `record_review` por posición con 17 argumentos (debe seguir pasando sin cambiar lo que comprueba).

**Interfaces:**
- Consumes: `lessons` (Task 2).
- Produces:
  - Tabla `practice_sessions(id uuid pk, user_id uuid fk auth.users cascade, source_lang, target_lang, kind text check in ('lesson','review','custom','retry'), lesson_id bigint null fk lessons, started_at timestamptz default now(), finished_at timestamptz null, cards int, first_try_correct int, recovered int, failed int)`; RLS solo select propio; sin insert/update/delete para clientes.
  - `public.start_session(p_id uuid, p_source text, p_target text, p_kind text, p_lesson_id bigint default null) returns void` (security definer; idempotente; id de otro usuario → `23505`).
  - `public.finish_session(p_id uuid, p_cards int, p_first_try_correct int, p_recovered int, p_failed int) returns void` (security definer; solo dueño, si no `P0002`; si ya terminada no cambia nada).
  - `review_logs.session_id uuid null fk practice_sessions on delete set null`; `record_review` se **elimina y recrea** con un 18.º parámetro `p_session_id uuid default null` al final (sesión de otro usuario → `42501`), resto idéntico a `20261210000002`.
  - `public.get_streak(p_today date default null) returns table(current_streak int, practiced_today boolean)` (se elimina la anterior): días locales (tz del perfil) consecutivos con al menos una sesión con `finished_at`; hoy sin sesión no rompe la racha.
  - `public.get_practice_days(p_from date, p_to date) returns table(day date)`: días locales con sesión terminada, ordenados.
  - Se eliminan `profiles.daily_goal`, `daily_goal_history`, `record_daily_goal()` y sus triggers, y la vista `daily_progress`.
- [ ] **Step 1: Write the failing tests.** Reescribir `05_streak.test.sql` (fechas fijas, tz `Europe/Madrid`, sesiones insertadas como postgres con `finished_at` a mediodía local):
  - sin sesiones → `(0, false)`; 3 días seguidos terminados → `(3, true)`; hoy sin sesión y ayer sí → racha de ayer y `false`; hueco ayer y hoy sí → `(1, true)`; sesión **sin** `finished_at` hoy no cuenta; 2 sesiones el mismo día cuentan 1; sesión terminada `2026-12-09 23:30 UTC` cuenta como `2026-12-10` en Madrid; otro usuario no altera mi racha.
  - `08_sessions.test.sql`: `start_session` dos veces con el mismo id → 1 fila; id ajeno → `23505`; `kind='x'` → `23514`; `finish_session` ajeno → `P0002`; segunda `finish_session` no cambia `finished_at`; cliente no puede `insert`/`update` en `practice_sessions` (`42501`); `record_review(..., p_session_id)` guarda `session_id`; con sesión ajena → `42501`; `get_practice_days('2026-12-01','2026-12-31')` devuelve los días esperados.
  - `hasnt_column('profiles','daily_goal')`, `hasnt_table('daily_goal_history')`.
- [ ] **Step 2:** `npx supabase test db` → FAIL en 05 y 08.
- [ ] **Step 3: Implement** la migración (eliminar dependencias en orden: triggers → función → tabla → vista → columna).
- [ ] **Step 4:** `npx supabase test db` → PASS (02 y 04 incluidos).
- [ ] **Step 5: Commit** `feat(db): sesiones terminadas y racha sin objetivo diario`

### Task 4: BD — mapa y sesiones de isla

**Files:**
- Create: `supabase/migrations/20261211000004_map_sessions_rpc.sql`, `supabase/tests/database/09_map.test.sql`

**Interfaces:**
- Consumes: Tasks 2–3; `user_courses.start_level`.
- Produces:
  - `public.get_map(p_source text, p_target text) returns table(lesson_id bigint, cefr text, topic_slug text, topic_name text, topic_icon text, topic_order int, lesson_ord int, total int, seen int, learned int, mastered int, due int, is_next boolean, is_last_practiced boolean)`, orden `cefr, topic_order, topic_id, lesson_ord`. `topic_name` en `p_source` (si falta, el slug). Para el usuario actual: `seen` = palabras con `card_states`; `learned` = fase `review`; `mastered` = `review` y `stability >= 21`; `due` = `due <= now()`. `is_next` = la primera lección con `seen < total` en ese orden empezando en el `start_level` del curso (A1 si no hay curso); ninguna si todas están vistas. `is_last_practiced` = `lesson_id` de la sesión `kind='lesson'` más reciente por `started_at`.
  - `build_session` se elimina y recrea con `p_new_lesson_id bigint default null` (último parámetro) y dos columnas más al final: `ipa text` (del lexema primario de `p_target`) y `lesson_id bigint` (si `p_new_lesson_id` contiene el concepto, ese; si no, la lección de menor id del concepto en `p_target`; puede ser nulo). Con `p_new_lesson_id`, las **nuevas** salen solo de esa lección (orden `lesson_concepts.ord`); vencidas y muy falladas no cambian.
  - `public.build_lesson_session(p_source text, p_target text, p_lesson_id bigint, p_activity text default 'flashcard')` con la misma tabla de salida que `build_session`: primero las de la lección vencidas (por `due`), luego las no vistas (por `ord`); excluye vistas no vencidas.
- [ ] **Step 1: Write the failing test** `09_map.test.sql` (idiomas `xa`→`xb`, dos temas con `sort_order` 2 y 1, niveles A1 y A2, `generate_lessons` como postgres, estados con `insert` como postgres):
  - orden de filas por nivel, `sort_order` y `ord`; `topic_name` en `xa`.
  - contadores `seen/learned/mastered/due` de una lección con estados mezclados (incluye `stability` 20.9 → no dominada y 21 → dominada).
  - `is_next`: usuario sin curso → primera lección de A1; con `start_level='A2'` → primera de A2 aunque A1 esté sin ver; lección completamente vista → pasa a la siguiente; todo visto → ninguna `true`.
  - `is_last_practiced` sigue a la última sesión `lesson`.
  - otro usuario ve sus propios contadores (0), no los míos.
  - `build_lesson_session` devuelve vencidas antes que nuevas, excluye vistas no vencidas, y vacío si nada aplica.
  - `build_session(..., p_new_lesson_id => L)` solo trae nuevas de `L`; `ipa` y `lesson_id` rellenos.
- [ ] **Step 2:** `npx supabase test db` → FAIL en 09.
- [ ] **Step 3: Implement** la migración.
- [ ] **Step 4:** `npx supabase test db` → PASS (03 incluido sin modificarlo).
- [ ] **Step 5: Commit** `feat(db): mapa de islas y sesiones por isla`

### Task 5: Vocabulario de muestra

**Files:**
- Create: `supabase/seed.sql`, `supabase/tests/database/10_seed.test.sql`
- Modify: `.github/workflows/ci.yml` (job `db`: tras `supabase db start`, `supabase db reset` si el arranque no aplicara el seed — comprobarlo en el Step 4)

**Interfaces:**
- Produces: temas `family` (Familia, orden 1), `food` (Comida, 2), `clothes` (Ropa, 3), `home` (Casa, 4), `school` (Escuela, 5), `travel` (Viajes, 6), `icon` = slug, nombres `es` y `en`. Reparto: A1 — family 25, food 30, home 12; A2 — food 22, clothes 10, school 21, travel 12 (132 conceptos reales). Cada concepto: `pos` correcto, lexema `es` primario (con pista si es ambiguo), lexema `en` primario con `ipa` (IPA americana entre barras) y alternativas aceptadas cuando existan (variantes UK incluidas), `freq_rank` plausible, al menos 1 de cada 3 con ejemplo emparejado `es`/`en`. Reglas del contenido del diseño general: verbos sin «to», artículo solo si forma parte de la expresión, números también en cifras. Al final, `select public.generate_lessons('en');`.
- [ ] **Step 1: Write the failing test** `10_seed.test.sql`: ≥ 130 conceptos con meta `en`; cada uno con primario `es` y `en`; todo primario `en` con `ipa` no nula; 6 temas con `sort_order` distintos; lecciones = `{family A1: 1 (25), food A1: 2 (20,10), home A1: 1, food A2: 1 (22), clothes A2: 1, school A2: 1 (21), travel A2: 1}`; ningún concepto sin lección.
- [ ] **Step 2:** `npx supabase db reset && npx supabase test db` → FAIL en 10.
- [ ] **Step 3: Implement** `supabase/seed.sql` (escrito a mano, idempotente no requerido: solo se aplica tras `db reset`).
- [ ] **Step 4:** `npx supabase db reset && npx supabase test db` → PASS todos (comprobar que 01–09 no dependen de un contenido vacío). Confirmar en CI que el seed se aplica.
- [ ] **Step 5: Commit** `feat(db): vocabulario de muestra A1–A2 con islas`

### Task 6: Dominio — calificación solo del primer intento

**Files:**
- Modify: `lib/features/flashcards/domain/grading.dart`, `test/features/flashcards/domain/grading_test.dart`

**Interfaces:**
- Produces: `ReviewRating gradeAnswer({required MatchKind match, bool userOverride = false})` (desaparecen `mode` y `attempt`; `AnswerMode` se mantiene en el fichero porque lo usan sesión y BD).
- [ ] **Step 1: Rewrite tests:** se mantienen `texto exacto -> good`, `texto con errata -> hard`, `fallo -> again`, `"Me ha entendido mal" -> good`, `ReviewRating.value 1..4` adaptados a la nueva firma; se eliminan (permiso concedido) `voz acierto al segundo intento -> hard`, `"Me ha entendido mal" en el 2º intento -> hard` y `attempt debe ser al menos 1`; nuevo: `override con errata -> good`.
- [ ] **Step 2:** `flutter test test/features/flashcards/domain/grading_test.dart` → FAIL (firma).
- [ ] **Step 3: Implement** la nueva firma.
- [ ] **Step 4:** `flutter test && flutter analyze` → PASS / sin issues.
- [ ] **Step 5: Commit** `refactor(domain): solo el primer intento cuenta para FSRS`

### Task 7: Dominio — cola de sesión con reintento

**Files:**
- Create: `lib/features/session/domain/session_queue.dart`, `test/features/session/domain/session_queue_test.dart`

**Interfaces:**
- Produces: `enum CardOutcome { firstTry, recovered, failed }`; `class SessionQueue` con `SessionQueue(List<int> conceptIds, {int retryGap = 3})`, `int? get current`, `int get attempt` (1 o 2 para `current`), `void answer({required bool correct})`, `bool get isFinished`, `int get total` (nº inicial), `int get settled` (tarjetas con resultado final), `Map<int, CardOutcome> get outcomes` (orden de inserción). Lanza `StateError` si se responde con la cola terminada. Ids duplicados en la entrada → `ArgumentError`.
- [ ] **Step 1: Write the failing tests:**
  - `[1,2,3,4,5]`, falla 1 y acierta el resto → orden visto `1,2,3,4,1,5`; `outcomes[1] == recovered`.
  - `[1,2]`, falla 1 → orden `1,2,1`.
  - `[1]`, falla 1 → `1,1`; falla otra vez → `isFinished`, `outcomes[1] == failed`.
  - falla 1 dos veces con `[1,2,3,4,5]` → 1 aparece exactamente 2 veces.
  - `attempt` es 2 solo en la reaparición; `settled` sube al acertar o al segundo fallo, no al primer fallo; `total` no cambia.
  - lista vacía → `isFinished` y `current == null`; `answer` con cola terminada → `StateError`.
- [ ] **Step 2:** `flutter test test/features/session` → FAIL.
- [ ] **Step 3: Implement.** Al primer fallo, la tarjeta se inserta en la posición `min(retryGap, pendientes.length)` de la lista de pendientes (tras quitar la actual).
- [ ] **Step 4:** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat(session): cola con un reintento a las 3 tarjetas`

### Task 8: Dominio — fase de isla, nickname, vehículo, mapa

**Files:**
- Create: `lib/features/map/domain/{island.dart, island_phase.dart, world_map.dart}`, `lib/features/profile/domain/{nickname.dart, vehicle.dart}` y sus tests en `test/features/...`

**Interfaces:**
- Produces:
  - `enum IslandPhase { campfire, huts, houses, buildings, city }`; `IslandPhase islandPhaseFor({required int total, required int seen, required int learned, required int mastered})`: `city` si `total > 0 && mastered == total`; si `seen < total` → `campfire`; si `learned * 4 >= total * 3` → `buildings`; si `learned * 2 >= total` → `houses`; si no → `huts`.
  - `class Island` (campos = columnas de `get_map` en camelCase, `fromRow(Map<String, dynamic>)`, `IslandPhase get phase`, `bool get isComplete => phase == IslandPhase.city`).
  - `class Archipelago { String topicSlug, topicName, topicIcon; List<Island> islands; }`, `class Sea { String cefr; List<Archipelago> archipelagos; int get total, learned, islandCount; }`, `class WorldMap { List<Sea> seas; Island? get next; Island? get lastPracticed; static WorldMap fromIslands(List<Island>) }` (agrupa respetando el orden recibido; mares sin islas no aparecen).
  - `enum NicknameCheck { ok, tooShort, tooLong, invalidChars, reserved }`, `NicknameCheck validateNickname(String raw)` (recorta espacios; reservados de Global Constraints sin distinguir mayúsculas), `const reservedNicknames`.
  - `enum Vehicle { boat, plane, balloon, submarine, train }` con `bool get freeAtStart` y `String get dbValue`; `enum VehicleColor { orange, teal, pink, violet, yellow, navy }` con `Color get color` y `dbValue`; `Vehicle.fromDb`, `VehicleColor.fromDb` (desconocido → `boat`/`orange`).
- [ ] **Step 1: Write the failing tests:** fases en los bordes (`total 20`: seen 19 → campfire; seen 20 learned 9 → huts; learned 10 → houses; learned 15 → buildings; mastered 20 → city; `total 0` → campfire); `WorldMap.fromIslands` agrupa 2 mares × 2 temas manteniendo orden y calcula `next`/`lastPracticed`; nicks `'ab'`→tooShort, 21 chars→tooLong, `'hola mundo'`/`'ñu_ñu'`→invalidChars, `'Admin'`→reserved, `' marinera '`→ok; vehículos libres = `{boat, plane, balloon}`.
- [ ] **Step 2:** `flutter test` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat(domain): fases de isla, mapa, nickname y vehículos`

### Task 9: Base de la app — dependencias, configuración, tema, router

**Files:**
- Modify: `pubspec.yaml`, `lib/main.dart`, `web/manifest.json`, `web/index.html` (título, color de tema `#0F4C81`), `.gitignore` (`config/local.json`), `test/smoke_test.dart`
- Create: `lib/app.dart`, `lib/core/{config.dart, supabase_providers.dart, router.dart, prefs.dart}`, `lib/core/theme/{palette.dart, app_theme.dart}`, `config/local.example.json`, `test/core/{app_theme_test.dart, router_test.dart}`

**Interfaces:**
- Produces:
  - `class AppConfig { static const supabaseUrl = String.fromEnvironment('SUPABASE_URL'); static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY'); }`; `main()` falla con mensaje claro si están vacías. Desarrollo: `flutter run -d chrome --dart-define-from-file=config/local.json` (ejemplo con la URL local `http://127.0.0.1:54321` y la clave anon que imprime `npx supabase status`).
  - Providers en `supabase_providers.dart`: `supabaseClientProvider` y `prefsProvider`. Cada tarea posterior declara el provider de su repositorio junto a él (`authRepositoryProvider` T10, `profileRepositoryProvider` T10, `mapRepositoryProvider` T12, `sessionRepositoryProvider` T13, `speechInputProvider` y `speakerProvider` T14), todos sobreescribibles en tests. Hasta que existan, el router de esta tarea recibe por parámetro dos funciones (`AuthStatus`, perfil completo) que en tests se simulan.
  - `Palette` (constantes de Global Constraints), `ThemeData buildTheme(Brightness)`; `themeModeProvider` (`system|light|dark`, guardado en `shared_preferences` clave `theme_mode`).
  - `GoRouter buildRouter({required Stream<AuthStatus> auth, required Future<bool> Function() isOnboarded})` (`AuthStatus` se declara aquí y lo implementa T10) con rutas `/login`, `/forgot-password`, `/set-password`, `/onboarding`, `/map`, `/progress`, `/profile` (las tres últimas en un `StatefulShellRoute` con barra inferior **Mapa · Progreso · Perfil**), `/session` (con `extra: SessionRequest`), `/journal`. Redirección: sin sesión → `/login`; con sesión y perfil sin `nickname` o sin curso → `/onboarding`; invitación/recuperación pendiente → `/set-password`. Estrategia de URL por hash (GitHub Pages).
  - `class Prefs { int lastCount; AnswerMode lastMode; ThemeMode themeMode; }` con lectura/escritura en `shared_preferences` (`last_count` por defecto 20, `last_mode` por defecto `voice`).
- [ ] **Step 1: Write the failing tests:** `buildTheme(light).colorScheme.primary == Palette.ocean`, `secondary == Palette.sun`; oscuro con fondo `#0A1F33`; router con repos falsos: sin sesión → `/login`; con sesión y sin nick → `/onboarding`; completo → `/map`; la barra inferior muestra exactamente «Mapa», «Progreso», «Perfil».
- [ ] **Step 2:** `flutter test` → FAIL.
- [ ] **Step 3: Implement** (añadir dependencias con `flutter pub add`).
- [ ] **Step 4:** `flutter test && flutter analyze && flutter build web --dart-define-from-file=config/local.example.json` → PASS.
- [ ] **Step 5: Commit** `feat(app): base con tema océano/sol, router y configuración`

### Task 10: Acceso — invitación, login, contraseña, repositorio de perfil

**Files:**
- Create: `lib/features/auth/data/auth_repository.dart`, `lib/features/auth/presentation/{login_screen.dart, set_password_screen.dart, forgot_password_screen.dart}`, `lib/features/profile/domain/profile.dart`, `lib/features/profile/data/profile_repository.dart`, tests de widgets y de repositorio en `test/features/{auth,profile}/`

**Interfaces:**
- Produces:
  - `abstract interface class AuthRepository { Stream<AuthStatus> watch(); AuthStatus get status; Future<void> signIn(String email, String password); Future<void> signOut(); Future<void> sendPasswordReset(String email); Future<void> setPassword(String password); }`, `AuthStatus` de T9 `{ signedOut, signedIn, needsPassword }` (`needsPassword` tras abrir un enlace de invitación o de recuperación). Implementación `SupabaseAuthRepository`; errores → `AuthFailure(String mensajeUsuario)` («Correo o contraseña incorrectos», «Sin conexión»…).
  - `class Profile { String? nickname; Vehicle vehicle; VehicleColor color; String? startLevel; String tz; bool get onboarded => nickname != null && startLevel != null; }`.
  - `abstract interface class ProfileRepository { Future<Profile> load(); Future<NicknameStatus> checkNickname(String nick); Future<NicknameStatus> saveIdentity({required String nickname, required Vehicle vehicle, required VehicleColor color}); Future<void> saveStartLevel(String cefr); Future<void> deleteAccount(); }`, `enum NicknameStatus { ok, taken, invalid, reserved }`. `saveIdentity` hace `update profiles` y mapea `23505 → taken`, `23514 → invalid`; `saveStartLevel` hace upsert en `user_courses ('es','en')` y fija `tz` con la zona del navegador si es válida.
- [ ] **Step 1: Write the failing tests:** login muestra error del repo y desactiva el botón mientras envía; «¿Olvidaste la contraseña?» envía y confirma «Te hemos enviado un correo»; set-password exige ≥ 8 caracteres y coincidencia; `SupabaseProfileRepository.saveIdentity` con un cliente falso que lanza `PostgrestException(code: '23505')` → `NicknameStatus.taken`.
- [ ] **Step 2:** `flutter test` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** `flutter test && flutter analyze && flutter build web ...` → PASS. Manual: con `npx supabase start`, invitar un correo desde Studio (`http://127.0.0.1:54323`), abrir el enlace desde Mailpit (`http://127.0.0.1:54324`), crear contraseña, cerrar sesión, entrar de nuevo, recuperar contraseña. Añadir `http://127.0.0.1:3000` / el puerto de `flutter run` a `additional_redirect_urls` si hace falta.
- [ ] **Step 5: Commit** `feat(auth): invitación, inicio de sesión y contraseñas`

### Task 11: Ilustración — piezas SVG planas

**Files:**
- Create: `lib/core/art/{sea_style.dart, island_art.dart, vehicle_art.dart, postcard_art.dart}`, `test/core/art/art_test.dart`
- Reference: `docs/superpowers/mockups/plan-3-viaje/viaje-v4-evolucion.html` (fases), `viaje-v3-archipielago.html` (islas), `viaje-v2.html` (vehículos)

**Interfaces:**
- Produces:
  - `class SeaStyle { Color water, sand, ground, accent; static SeaStyle forCefr(String cefr); }` — A1 tropical (palmeras, arena cálida), A2 costa (verde suave), B1 bosque (pinos), B2 nieve (blanco/azulado), C1 volcán (rocas oscuras, brillo naranja).
  - `Widget IslandArt({required IslandPhase phase, required SeaStyle sea, required String topicIcon, double size = 120})` — isla + construcciones de la fase (hoguera, cabañas, casas, edificios, ciudad, como en los bocetos) + banderín con emblema del tema (`family, food, clothes, home, school, travel`, desconocido → genérico).
  - `Widget VehicleArt({required Vehicle vehicle, required VehicleColor color, double size = 32})`.
  - `Widget PostcardHeader({required IslandPhase phase, required SeaStyle sea, required String topicIcon})` (franja ilustrada de la postal).
  - Todo con `SvgPicture.string` generado por funciones puras `String islandSvg(...)`, `vehicleSvg(...)`.
- [ ] **Step 1: Write the failing tests:** para cada combinación fase × nivel × emblema, `islandSvg` produce XML válido (parsear con `package:xml` en dev) y el widget se construye sin excepciones; fases distintas producen SVG distintos; color del vehículo aparece en su SVG.
- [ ] **Step 2:** `flutter test test/core/art` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** `flutter test && flutter analyze` → PASS; revisión visual con una pantalla de depuración temporal o captura del mapa en Task 12.
- [ ] **Step 5: Commit** `feat(art): islas por fase y mar, emblemas y vehículos`

### Task 12: Mapa — inicio, ficha de isla, brújula, «Practicar»

**Files:**
- Create: `lib/features/map/data/map_repository.dart`, `lib/features/map/presentation/{map_screen.dart, sea_section.dart, island_sheet.dart, compass_sheet.dart, practice_settings_sheet.dart}`, `lib/features/session/domain/session_card.dart` (`SessionCard` y `SessionRequest`), tests de widgets en `test/features/map/`

**Interfaces:**
- Consumes: `Island`, `WorldMap` (Task 8), arte (Task 11), `Prefs` (Task 9), `get_map` y `get_streak` (Tasks 3–4).
- Produces:
  - `abstract interface class MapRepository { Future<WorldMap> load(); Future<StreakInfo> streak(); }`, `class StreakInfo { int current; bool practicedToday; }`.
  - `class SessionCard { int conceptId; String prompt; String? hint; List<String> accepted; String? exampleSource, exampleTarget; String cefr; String kind; String? ipa; int? lessonId; }` con `fromRow` (columnas de `build_session`).
  - `sealed class SessionRequest` con `LessonRequest(Island island, AnswerMode mode)`, `ReviewRequest({required int count, required AnswerMode mode, List<String> levels, List<String> topics, List<String> pos, int? newLessonId})`, `RetryRequest(List<SessionCard> cards, AnswerMode mode)`.
- Comportamiento (de la spec): barra superior con vehículo + `@nick`, racha y (3b) nivel; un bloque por mar con cabecera «Mar A2 · 140 / 900 palabras · 45 islas» y paisaje `SeaStyle`; archipiélagos con nombre del tema; islas en zigzag (desplazamiento horizontal determinista por `lessonId % 3`), aro de progreso (`learned/total`), número naranja si `due > 0`, estrella si completa; chip «Tu siguiente destino» en `next`; vehículo junto a `lastPracticed`. Al abrir, desplaza hasta `next` (o `lastPracticed`). Botón de **brújula**: hoja con la lista de mares (nivel, % y nº de islas) para saltar, y «Volver a mi destino». Tocar isla: hoja con emblema, «Isla N · Archipiélago · Mar», `learned` de `total` con barra, tarjetas «por repasar» (`due`), «por descubrir» (`total - seen`), «dominadas», botón **Practicar aquí** y «Modo: voz/texto». Botón flotante amarillo **Practicar** con subtítulo «repaso del día · {count} · {modo}» → `ReviewRequest(count: prefs.lastCount, mode: prefs.lastMode, newLessonId: map.next?.lessonId)`; pulsación larga o enlace «Personalizar» → hoja con nº de tarjetas (10/20/30/50), niveles, temas y tipos de palabra (chips) y modo, que guarda `lastCount`/`lastMode`. Errores de carga → mensaje y «Reintentar».
- [ ] **Step 1: Write the failing tests** (repo falso con 2 mares): cabeceras con contadores correctos; chip de siguiente destino en la isla `isNext`; insignia naranja con `due`; tocar isla abre hoja con «Practicar aquí» y navega a `/session` con `LessonRequest`; el botón Practicar navega con `ReviewRequest(count: 20, mode: voice, newLessonId: next.id)`; brújula lista los mares; error del repo → «Reintentar» recarga; mapa vacío (sin contenido) → «Aún no hay islas».
- [ ] **Step 2:** `flutter test test/features/map` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** `flutter test && flutter analyze && flutter build web ...` → PASS; manual en Chrome (vista móvil) contra la BD local con el seed.
- [ ] **Step 5: Commit** `feat(map): mapa de mares, archipiélagos e islas`

### Task 13: Sesión — repositorio y motor

**Files:**
- Create: `lib/features/session/domain/{session_engine.dart, session_summary.dart}`, `lib/features/session/data/session_repository.dart`, `test/features/session/domain/session_engine_test.dart`

**Interfaces:**
- Consumes: `SessionCard`, `SessionRequest` (Task 12), `SessionQueue` (Task 7), `gradeAnswer`, `matchTyped`, `matchSpoken`, `FsrsScheduler`, `CardProgress` (Plan 1 y Task 6), RPC de Tasks 3–4.
- Produces:
  - `abstract interface class SessionRepository { Future<List<SessionCard>> buildLesson(int lessonId); Future<List<SessionCard>> buildReview(ReviewRequest r); Future<Map<int, CardProgress>> loadStates(List<int> conceptIds); Future<void> start(String sessionId, String kind, int? lessonId); Future<void> record(ReviewRecord r); Future<void> finish(String sessionId, SessionSummary s); }`. `loadStates` lee `card_states` propios.
  - `class ReviewRecord` con los campos de `record_review` (`reviewId` uuid v4, `conceptId`, `mode`, `rating`, `answer`, `correct`, `msElapsed`, `CardProgress next`, `sessionId`).
  - `sealed class Feedback { SessionCard card; }`: `Correct(MatchKind match)`, `Wrong(String? heard)`, `NothingHeard` (no cuenta, se repite la escucha).
  - `class SessionEngine` — `SessionEngine({required List<SessionCard> cards, required Map<int, CardProgress> states, required SessionRepository repo, required String sessionId, required AnswerMode mode, FsrsScheduler? scheduler, DateTime Function()? now})`; `SessionCard? get current`; `int get attempt`; `int get settled`, `int get total`; `Feedback submitText(String text)`; `Feedback submitSpoken(List<String> alternatives)` (lista vacía → `NothingHeard`); `Feedback dontKnow()`; `void overrideCorrect()` (solo tras `Wrong` en voz); `Future<void> next()`; `bool get isFinished`; `SessionSummary get summary`.
  - `class SessionSummary { int cards, firstTryCorrect, recovered, failed; Duration duration; List<SessionCard> failedCards; List<SessionCard> stamped; }`.
- Reglas: la calificación y el registro se hacen en `next()` (para permitir «Me ha entendido mal»); solo si `attempt == 1` se llama a `repo.record` con `gradeAnswer(...)` y `scheduler.review(states[id] ?? CardProgress.newCard(id, now), rating, now)`; el reintento solo alimenta `SessionQueue`. Un fallo de `repo.record` se reintenta una vez y, si persiste, se propaga como error de red (la UI muestra «Sin conexión, reintentar»).
- [ ] **Step 1: Write the failing tests** (repo falso que guarda llamadas, `now` fijo, `FsrsScheduler(enableFuzzing: false)`):
  - acierto exacto → `record` con rating `good` y `next.reps == 1`; errata → `hard`.
  - fallo y luego acierto en el reintento → exactamente **un** `record` (rating `again`) y `summary.recovered == 1`.
  - doble fallo → un `record`, `summary.failed == 1`, `failedCards` la contiene.
  - fallo en voz + `overrideCorrect()` → `record` con `good`, `correct == true`, y la tarjeta no se reencola.
  - `submitSpoken([])` → `NothingHeard`, sin `record` y sin consumir intento.
  - `dontKnow()` → `again` y reencolada.
  - el `record` ocurre en `next()` de cada tarjeta, antes de terminar la sesión (Review Focus 1).
  - `sessionId` viaja en cada `ReviewRecord`.
  - cartas vacías → `isFinished` inmediato (Review Focus 3).
- [ ] **Step 2:** `flutter test test/features/session` → FAIL.
- [ ] **Step 3: Implement** (`SupabaseSessionRepository` incluido; `uuid` como dependencia si no basta `crypto`).
- [ ] **Step 4:** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat(session): motor de sesión con registro del primer intento`

### Task 14: Sesión — pantalla de la postal, voz, texto y respuesta

**Files:**
- Create: `lib/features/session/data/{speech_input.dart, speaker.dart}`, `lib/features/session/presentation/{session_screen.dart, postcard.dart, answer_area.dart, reveal_panel.dart}`, `test/features/session/presentation/session_screen_test.dart`
- Modify: `web/index.html` si el reconocimiento lo requiere (nada de claves)

**Interfaces:**
- Consumes: `SessionEngine`, `SessionRequest`, arte (Task 11).
- Produces:
  - `abstract interface class SpeechInput { Future<bool> get available; Future<SpeechResult> listenOnce({String localeId = 'en-US', Duration timeout = const Duration(seconds: 6)}); Future<void> stop(); }`, `sealed class SpeechResult`: `Heard(List<String> alternatives)`, `NothingHeard()`, `Unavailable()`. Implementación con `speech_to_text`.
  - `abstract interface class Speaker { Future<void> speak(String text, {String lang = 'en-US'}); }` con `flutter_tts`.
- Comportamiento (spec y boceto `viaje-v2.html` nº 2): cabecera con ✕ (confirma «¿Salir? Lo respondido se guarda»), barra `settled/total`, contador «7 / 20». Postal ligeramente girada con `PostcardHeader`, «A2 · ARCHIPIÉLAGO · TIPO», palabra, pista y «Dilo en inglés». Modo voz: botón rectangular redondeado grande azul «Pulsa y habla» + «Te escucho en inglés»; escuchando → amarillo «Escuchando…»; `NothingHeard` → «No te he oído, prueba otra vez» sin penalizar; debajo «Escribir» (borde azul) y «No lo sé» (gris), mismo tamaño. Modo texto: campo con autofoco, enviar con Intro o botón «Comprobar»; «No lo sé». Si `SpeechInput.available` es falso, se usa texto y aparece un aviso discreto. Respuesta: sello verde «¡BIEN!» al acertar (errata: «Casi: era …»); fallo: «Has dicho “…”» o «No pasa nada», palabra correcta; siempre `speak(accepted.first)` y botón 🔊, IPA, ejemplo y traducción; en voz tras fallo, «Me ha entendido mal (era correcto)»; botón **Siguiente** (nunca automático). Al terminar → `/journal` con el resumen. Carga de sesión vacía → «Nada que repasar ahora» + «Volver al mapa».
- [ ] **Step 1: Write the failing tests** (fakes de `SessionRepository`, `SpeechInput`, `Speaker`): acierto por texto muestra el sello y llama a `speak('apple')`; fallo por voz muestra «Has dicho “bank”» y el botón «Me ha entendido mal»; `NothingHeard` muestra el aviso y no avanza; `Unavailable` → aparece el campo de texto (Review Focus 2); «No lo sé» revela la respuesta; tras «Siguiente» la tarjeta fallada reaparece 3 tarjetas después; ✕ pide confirmación; sesión vacía → «Nada que repasar ahora».
- [ ] **Step 2:** `flutter test test/features/session` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** `flutter test && flutter analyze && flutter build web ...` → PASS; manual en Chrome Android y Safari iOS (servido en la red local con `flutter run -d web-server --web-hostname 0.0.0.0`; el micro exige HTTPS o `localhost`: si no hay HTTPS, probar la voz en la Task 17 ya desplegado).
- [ ] **Step 5: Commit** `feat(session): tarjeta-postal con voz, texto y reintento`

### Task 15: Diario de viaje, racha y «Repasar las falladas»

**Files:**
- Create: `lib/features/session/presentation/journal_screen.dart`, `test/features/session/presentation/journal_screen_test.dart`
- Modify: `session_screen.dart` (llamar a `start` al empezar y `finish` al acabar)

**Interfaces:**
- Consumes: `SessionSummary`, `SessionRepository.finish`, `MapRepository.streak`, `RetryRequest`.
- Comportamiento: página de cuaderno (papel `#FFFAF0`, líneas suaves) titulada «Diario de viaje» con la fecha; postales en miniatura de la sesión (selladas las de primer intento y recuperadas, sin sello las falladas); cifras «Aciertos a la primera», «Recuperadas», «Falladas», tiempo; racha actualizada («🔥 4 días» y, si es el primer día de hoy, «¡Día sumado a tu racha!»); botón **Repasar las falladas** (solo si hay) → `/session` con `RetryRequest` (sesión `kind='retry'`, sus respuestas sí se registran); botón «Volver al mapa». `finish` se llama una vez al llegar al diario; si falla, reintento y aviso sin bloquear.
- [ ] **Step 1: Write the failing tests:** cifras correctas a partir de un `SessionSummary`; botón de falladas ausente con 0 falladas; `finish` llamado exactamente una vez aunque se reconstruya el widget; muestra la racha que devuelve el repo.
- [ ] **Step 2:** `flutter test` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** `flutter test && flutter analyze && flutter build web ...` → PASS.
- [ ] **Step 5: Commit** `feat(session): diario de viaje y racha al terminar`

### Task 16: Primera vez, Progreso y Perfil

**Files:**
- Create: `lib/features/onboarding/presentation/{onboarding_flow.dart, nickname_step.dart, level_step.dart, mic_step.dart, tutorial_step.dart}`, `lib/features/progress/presentation/progress_screen.dart`, `lib/features/profile/presentation/profile_screen.dart`, tests de widgets
- Modify: `MapRepository` (añadir `Future<List<DateTime>> practiceDays(DateTime from, DateTime to)` → `get_practice_days`)

**Interfaces:**
- Consumes: `ProfileRepository`, `validateNickname`, `Vehicle`, `SpeechInput`, `WorldMap`, `Prefs`.
- Comportamiento:
  - **Primera vez** (boceto `viaje-v2.html` nº 3), indicador «Antes de zarpar · N de 4»: (1) «¿Cómo te llamarán en el viaje?» campo con prefijo `@`, validación local inmediata con `validateNickname` y comprobación remota con `checkNickname` tras 400 ms sin escribir («✓ libre», «ocupado», «no permitido»); vehículos libres seleccionables y bloqueados en gris con «logro»/«Nv 10»; selector de color; guarda con `saveIdentity` (si devuelve `taken`, se muestra aunque antes dijera libre: Review Focus 4). (2) «¿Desde qué mar empiezas?» A1…C1 con descripción breve → `saveStartLevel`. (3) Micrófono: explica para qué, pide permiso con una prueba «Di *hello*»; aciertes o no, se puede continuar; si `Unavailable` o se deniega, explica que se usará texto y guarda `lastMode = text`. (4) Tutorial de 3 páginas (mapa, postal, sellos) con «Saltar». Al acabar → `/map`.
  - **Progreso:** «Palabras aprendidas» con una barra por mar (`learned/total`, color del mar) y calendario del mes actual con los días practicados (`practiceDays`) marcados, navegable a meses anteriores, y la racha actual.
  - **Perfil** (boceto `viaje-v2.html` nº 5): vehículo grande, `@nick` con lápiz (mismo control que el onboarding), «navegando en A2» (mar de `next`), racha, palabras aprendidas, dominadas; filas: Cambiar vehículo, Tema (Sistema/Claro/Oscuro), Cerrar sesión, Borrar cuenta (pide escribir el nick para confirmar; llama a `deleteAccount` y vuelve a `/login`).
- [ ] **Step 1: Write the failing tests:** nick inválido desactiva «Siguiente» y muestra el motivo; nick ocupado tras guardar muestra «ocupado»; los vehículos bloqueados no se pueden elegir; paso de micro con `Unavailable` guarda modo texto; tutorial «Saltar» lleva al mapa; Progreso pinta una barra por mar y marca los días devueltos; Borrar cuenta exige el nick exacto antes de habilitar el botón.
- [ ] **Step 2:** `flutter test` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** `flutter test && flutter analyze && flutter build web ...` → PASS; manual del recorrido completo en local.
- [ ] **Step 5: Commit** `feat(app): primera vez, progreso y perfil`

### Task 17: Despliegue — GitHub Pages, keep-alive y guía

**Files:**
- Create: `.github/workflows/deploy.yml`, `.github/workflows/keep-alive.yml`, `docs/despliegue.md`
- Modify: `.github/workflows/ci.yml` (el build de CI usa `--dart-define-from-file=config/local.example.json`), `CLAUDE.md` (comando de ejecución local)

**Interfaces:**
- `deploy.yml`: en push a `main` y manual; Flutter 3.47.9; `flutter build web --release --base-href /GALDI/ --dart-define=SUPABASE_URL=${{ secrets.SUPABASE_URL }} --dart-define=SUPABASE_ANON_KEY=${{ secrets.SUPABASE_ANON_KEY }}`; `actions/upload-pages-artifact` + `actions/deploy-pages`; permisos `pages: write`, `id-token: write`.
- `keep-alive.yml`: `cron: '0 6 */3 * *'` y manual; `curl -fsS "$SUPABASE_URL/rest/v1/languages?select=code&limit=1" -H "apikey: $SUPABASE_ANON_KEY"`.
- `docs/despliegue.md` (pasos del autor, sin datos personales): crear proyecto Supabase con la cuenta de GitHub del proyecto; `npx supabase link`; `npx supabase db push --include-seed`; en Authentication desactivar registro, poner *Site URL* `https://javiierruizz7.github.io/GALDI/` y añadirla a *Redirect URLs*; secretos `SUPABASE_URL` y `SUPABASE_ANON_KEY` en GitHub; activar Pages con «GitHub Actions»; invitar usuarios desde Authentication → Invite user.
- [ ] **Step 1:** validar los YAML (`npx --yes action-validator` o `actionlint` si está disponible; si no, revisión manual y ejecución en el PR).
- [ ] **Step 2:** `flutter test && flutter analyze && npx supabase test db && flutter build web --release --base-href /GALDI/ --dart-define-from-file=config/local.example.json` → PASS; comprobar que `build/web/index.html` lleva `<base href="/GALDI/">`.
- [ ] **Step 3: Commit** `ci: despliegue en GitHub Pages y keep-alive de Supabase`
- [ ] **Step 4:** pedir al autor que siga `docs/despliegue.md` (pasos manuales) y, con su permiso, push/PR. Prueba manual final en móvil real (Chrome Android y Safari iOS) del recorrido de la spec: invitación → primera vez → lección con un fallo recuperado y otro doble → diario → racha → isla que cambia de fase.
