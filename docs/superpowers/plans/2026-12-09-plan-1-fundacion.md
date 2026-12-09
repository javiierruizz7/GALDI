# Plan 1 — Fundación (backend + lógica de dominio) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dejar listos el esquema de Supabase (contenido + progreso + RLS + RPCs de sesión, repaso, racha y borrado de cuenta) y la lógica pura en Dart (corrección de respuestas, calificación y FSRS), todo con tests y CI.

**Architecture:** La base de datos Postgres (Supabase) es la fuente de verdad: elige las tarjetas (`build_session`) y guarda cada repaso de forma idempotente (`record_review`). La app calcula el siguiente estado FSRS en el cliente con el paquete `fsrs` y lo envía. La lógica de corrección es Dart puro, sin dependencias de UI, para testearla aislada.

**Tech Stack:** Flutter/Dart 3, paquete `fsrs`, Supabase CLI (vía `npx supabase`, con Docker), Postgres + pgTAP, GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-09-app-idiomas-design.md`

## Hoja de ruta de planes

El diseño cubre tres subsistemas; cada uno tiene su propio plan y produce software que se puede probar por separado:
1. **Plan 1 — Fundación** (este): esquema, RPCs y lógica de dominio.
2. **Plan 2 — Contenido**: pipeline Python en `tools/content/` → dataset A1–C1 → seed idempotente. Se escribe al terminar el Plan 1.
3. **Plan 3 — App**: auth, onboarding, configurar sesión, tarjeta en modo texto y voz, TTS, estadísticas, racha, PWA, keep-alive y despliegue en GitHub Pages. (Recordatorios y apps nativas: futuro.) Se escribe al terminar el Plan 1 (puede ir en paralelo con el Plan 2 usando datos de prueba).

## Global Constraints

- Idiomas por código ISO 639-1 en texto (`'es'`, `'en'`); ninguna tabla ni función asume es/en: siempre se reciben `source_lang`/`target_lang`.
- Niveles CEFR válidos en v1: `'A1','A2','B1','B2','C1'` (el `check` admite también `'C2'` para el futuro).
- Actividad v1: `activity = 'flashcard'`.
- Valores de perfil por defecto: `base_lang = 'es'`, `daily_goal = 20`, `tz = 'Europe/Madrid'`.
- Sesión: vencidas primero (más atrasadas antes); luego muy falladas hasta `ceil(0.2 * N)`; luego nuevas por `freq_rank` ascendente hasta N. Si las vencidas son ≥ N, solo vencidas.
- Calificación: texto exacto → Good; errata (Levenshtein 1, palabra ≥ 5 letras) → Hard; voz acierto 1er intento → Good, 2º → Hard; fallo → Again; «Me ha entendido mal» → Good en 1er intento, Hard en 2º.
- Racha = días consecutivos con `daily_goal` cumplido en la zona horaria del perfil.
- RLS activado en todas las tablas: contenido solo lectura para `authenticated`; tablas de usuario solo filas propias.
- Paquete Dart: `galdi`; org `dev.galdi`; plataforma `web` (Android/iOS se añadirán en el futuro con `flutter create --platforms android,ios .`).

## Review Focus

1. **Reintento de red al guardar un repaso** (la app es solo online): enviar dos veces el mismo `review_id` no debe duplicar el log ni avanzar dos veces la tarjeta → test en Task 5.
2. **Repaso cerca de medianoche**: un repaso a las 23:30 hora de Madrid cuenta para ese día, no para el siguiente en UTC → test en Task 6.
3. **Respuestas con puntuación, guiones, apóstrofos o tildes** (`"Ice-cream!"`, `"dont"`, `"café"`) frente a `ice cream`, `don't`, `cafe` → tests en Task 7.
4. **Filtros que agotan el vocabulario**: pedir N=20 cuando solo quedan 3 conceptos que cumplen los filtros devuelve 3 filas, sin error → test en Task 4.
5. **Conceptos sin palabra en el idioma base o en el idioma a aprender** no deben aparecer nunca en una sesión → test en Task 4.

---

### Task 1: Esqueleto del proyecto y CI

**Files:**
- Create: proyecto Flutter en la raíz (`pubspec.yaml`, `lib/main.dart`, `web/`, `test/`)
- Create: `analysis_options.yaml`, `package.json`, `.github/workflows/ci.yml`, `README.md`
- Test: `test/smoke_test.dart`

**Interfaces:**
- Produces: paquete Dart `galdi`; `npx supabase` disponible por `package.json` (devDependency `supabase`); workflow CI con jobs `flutter` y `db`.

- [ ] **Step 1:** `flutter create --project-name galdi --org dev.galdi --platforms web .` en la raíz del repositorio. Borrar el contador de ejemplo y dejar `main.dart` con un `MaterialApp` cuyo `home` muestre el texto `GALDI`.
- [ ] **Step 2:** Escribir `test/smoke_test.dart`: `testWidgets('arranca y muestra GALDI', ...)` → `expect(find.text('GALDI'), findsOneWidget)`.
- [ ] **Step 3:** `dart pub add fsrs` y `flutter pub add --dev very_good_analysis`; `analysis_options.yaml` incluye `package:very_good_analysis/analysis_options.yaml` y desactiva `public_member_api_docs`.
- [ ] **Step 4:** Ejecutar `flutter analyze && flutter test && flutter build web`. Esperado: `No issues found!`, `All tests passed!` y `✓ Built build/web`.
- [ ] **Step 5:** `npm init -y && npm i -D supabase` y `npx supabase init`; en `supabase/config.jsonc`, dentro de `auth`, poner `"enable_signup": false` (acceso solo por invitación). Comprobar `npx supabase --version`.
- [ ] **Step 6:** `.github/workflows/ci.yml` en `push` y `pull_request`: job `flutter` (`subosito/flutter-action@v2`, canal stable → `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build web`) y job `db` (`supabase/setup-cli@v1` → `supabase db start` → `supabase test db`).
- [ ] **Step 7:** `README.md` con los requisitos (Flutter, Docker, Node) y los comandos `flutter test` y `npx supabase start / test db`.
- [ ] **Step 8:** Commit `chore: esqueleto Flutter, Supabase CLI y CI` (incluye `docs/`).

### Task 2: Esquema de contenido

**Files:**
- Create: `supabase/migrations/20261209000001_content_schema.sql`
- Test: `supabase/tests/database/01_content_schema.test.sql`

**Interfaces:**
- Produces (tablas, todas con RLS `select` para `authenticated`, sin escritura de cliente):
  - `languages(code text pk, name text not null)`
  - `concepts(id bigint identity pk, pos text not null, image_url text)` — `pos` en `('noun','verb','adjective','adverb','preposition','pronoun','conjunction','determiner','interjection','phrase','number')`
  - `lexemes(id bigint identity pk, concept_id fk cascade, lang fk, text text not null, is_primary bool default false, hint text)`, único `(concept_id, lang, text)` e índice único parcial: un solo `is_primary` por `(concept_id, lang)`
  - `concept_lang_meta(concept_id fk, lang fk, cefr text check in A1..C2, freq_rank int not null, pk (concept_id, lang))`
  - `topics(id bigint identity pk, slug text unique)`, `topic_names(topic_id, lang, name, pk(topic_id, lang))`, `concept_topics(concept_id, topic_id, pk)`
  - `examples(id bigint identity pk, concept_id fk, lang fk, text not null, group_id uuid not null)`, único `(group_id, lang)`
  - Fila inicial: `languages` con `('es','Español'), ('en','English')`

- [ ] **Step 1:** Test pgTAP con `plan(...)`: `has_table` para las 9 tablas; `throws_ok` al insertar un segundo `is_primary = true` para el mismo `(concept_id, lang)`; `throws_ok` con `cefr = 'D1'`; como rol `authenticated`, `select` de `lexemes` funciona e `insert` lanza `42501`; como rol `anon`, `select count(*)` de `lexemes` devuelve 0; `results_eq` con `languages` = `es, en`.
- [ ] **Step 2:** `npx supabase start && npx supabase test db`. Esperado: FAIL (las tablas no existen).
- [ ] **Step 3:** Escribir la migración con las tablas, los índices de `lexemes(concept_id, lang)` y `concept_lang_meta(lang, cefr, freq_rank)`, y las políticas RLS.
- [ ] **Step 4:** `npx supabase db reset && npx supabase test db`. Esperado: PASS.
- [ ] **Step 5:** Commit `feat(db): esquema de contenido multi-idioma`.

### Task 3: Esquema de usuario, RLS y borrado de cuenta

**Files:**
- Create: `supabase/migrations/20261209000002_user_schema.sql`
- Create: `supabase/tests/database/00_helpers.sql` (función `tests.as_user(uuid)` que crea el usuario en `auth.users` si no existe, hace `set local role authenticated` y fija `request.jwt.claims` con `sub`)
- Test: `supabase/tests/database/02_user_schema.test.sql`

**Interfaces:**
- Produces:
  - `profiles(user_id uuid pk fk auth.users cascade, display_name text, base_lang text fk default 'es', daily_goal int default 20 check > 0, reminder_time time, tz text default 'Europe/Madrid')` y trigger `on auth.users insert` que crea el perfil
  - `user_courses(user_id, source_lang, target_lang, start_level text, created_at, pk(user_id, source_lang, target_lang))`
  - `card_states(user_id, concept_id, source_lang, target_lang, activity text default 'flashcard', stability float8, difficulty float8, due timestamptz not null, phase text check in ('learning','review','relearning'), step int, reps int default 0, lapses int default 0, last_rating smallint, last_review timestamptz, pk(user_id, concept_id, source_lang, target_lang, activity))`, con índice `(user_id, source_lang, target_lang, activity, due)`
  - `review_logs(id uuid pk, user_id, concept_id, source_lang, target_lang, activity, mode text check in ('text','voice'), rating smallint check 1..4, answer text, correct bool, ms_elapsed int, reviewed_at timestamptz default now())`
  - RLS: `select/insert/update/delete` solo cuando `user_id = auth.uid()` (en `review_logs`, sin `update`)
  - `delete_my_account() returns void`, `security definer`: borra `auth.users where id = auth.uid()` y el resto cae en cascada

- [ ] **Step 1:** Tests:
  - al crear un usuario existe su perfil con `daily_goal = 20` y `tz = 'Europe/Madrid'`;
  - el usuario A inserta una fila en `card_states` y, como usuario B, `select count(*)` devuelve 0;
  - B no puede insertar con `user_id` de A (`42501`);
  - `delete_my_account()` ejecutado como A deja 0 filas de A en `profiles`, `card_states` y `review_logs`.
- [ ] **Step 2:** `npx supabase test db`. Esperado: FAIL.
- [ ] **Step 3:** Escribir la migración.
- [ ] **Step 4:** `npx supabase db reset && npx supabase test db`. Esperado: PASS.
- [ ] **Step 5:** Commit `feat(db): perfiles, progreso, RLS y borrado de cuenta`.

### Task 4: RPC `build_session`

**Files:**
- Create: `supabase/migrations/20261209000003_build_session.sql`
- Create: `supabase/seed.sql` (fixture pequeño: unos 30 conceptos es/en repartidos en A1–B1, 3 tópicos, varios `pos`, un concepto sin lexema `es` y otro sin lexema `en`)
- Test: `supabase/tests/database/03_build_session.test.sql`

**Interfaces:**
- Produces: `build_session(p_source text, p_target text, p_count int, p_levels text[] default null, p_topics text[] default null, p_pos text[] default null, p_activity text default 'flashcard') returns table(concept_id bigint, prompt text, hint text, accepted text[], example_source text, example_target text, cefr text, kind text)`
  - `security invoker`, usa `auth.uid()`; `p_topics` son *slugs*; `null` = sin filtro
  - `prompt`/`hint` = lexema `is_primary` en `p_source`; `accepted` = todos los lexemas en `p_target` con el primario primero; `cefr` de `concept_lang_meta` en `p_target`
  - `kind` ∈ `'due' | 'leech' | 'new'`; filas en orden de prioridad (el barajado lo hace la app)
  - **leech** = no vencida y (`last_rating = 1` o `lapses >= 3`), ordenadas por `lapses desc`
  - Los filtros se aplican a los tres grupos; se excluyen los conceptos sin primario en `p_source` o sin lexemas en `p_target`

- [ ] **Step 1:** Tests (fijar `card_states` como el usuario de prueba antes de cada caso):
  - sin progreso, N=5, niveles `{A1}` → 5 filas `kind='new'` con `freq_rank` ascendente y todas `cefr='A1'`;
  - 2 vencidas + 1 leech + N=10 → orden `due, due, leech, new…`, 10 filas, la más atrasada primero;
  - 12 vencidas y N=10 → 10 filas, todas `due`;
  - 5 leeches y N=10 → como mucho 2 `leech`;
  - filtro de tópico `{'food'}` → todas las filas pertenecen a ese tópico;
  - el filtro deja 3 conceptos y N=20 → 3 filas;
  - los dos conceptos incompletos del fixture no aparecen nunca;
  - `accepted[1]` es el lexema primario.
- [ ] **Step 2:** `npx supabase db reset && npx supabase test db`. Esperado: FAIL.
- [ ] **Step 3:** Implementar en SQL: CTE `eligible` (filtros + lexemas completos), luego `due` → `leech` → `new`, cada grupo con su `limit` calculado sobre lo que queda.
- [ ] **Step 4:** `npx supabase db reset && npx supabase test db`. Esperado: PASS.
- [ ] **Step 5:** Commit `feat(db): build_session con prioridad vencidas/falladas/nuevas`.

### Task 5: RPC `record_review` idempotente

**Files:**
- Create: `supabase/migrations/20261209000004_record_review.sql`
- Test: `supabase/tests/database/04_record_review.test.sql`

**Interfaces:**
- Produces: `record_review(p_review_id uuid, p_concept_id bigint, p_source text, p_target text, p_mode text, p_rating smallint, p_answer text, p_correct bool, p_ms_elapsed int, p_stability float8, p_difficulty float8, p_due timestamptz, p_phase text, p_step int, p_reps int, p_lapses int, p_activity text default 'flashcard') returns void`
  - En una transacción: `insert into review_logs ... on conflict (id) do nothing`; si no se insertó nada, sale sin tocar `card_states`; si se insertó, hace upsert en `card_states` con los valores recibidos, `last_rating = p_rating` y `last_review = now()`.

- [ ] **Step 1:** Tests:
  - la primera llamada crea un log y un `card_states` con `reps = 1`;
  - repetir el mismo `p_review_id` con `p_reps = 2` → sigue habiendo 1 log y `reps = 1`;
  - una segunda llamada con otro `review_id` actualiza `due` y `last_rating`.
- [ ] **Step 2:** Ejecutar `npx supabase test db`. Esperado: FAIL.
- [ ] **Step 3:** Implementar la función.
- [ ] **Step 4:** `npx supabase db reset && npx supabase test db`. Esperado: PASS.
- [ ] **Step 5:** Commit `feat(db): record_review idempotente`.

### Task 6: Progreso diario y racha

**Files:**
- Create: `supabase/migrations/20261209000005_streak.sql`
- Test: `supabase/tests/database/05_streak.test.sql`

**Interfaces:**
- Produces:
  - vista `daily_progress(user_id, day date, cards int, correct int)` que agrupa `review_logs` por `(reviewed_at at time zone profiles.tz)::date`, con `security_invoker = true`
  - `get_streak(p_today date default null) returns table(current_streak int, today_count int, daily_goal int)`: si `p_today` es `null`, se usa la fecha actual en la `tz` del perfil. La racha cuenta hacia atrás los días con `cards >= daily_goal`, empezando por hoy si hoy está cumplido y, si no, por ayer (un día a medias no la rompe).

- [ ] **Step 1:** Tests con `daily_goal` = 2:
  - logs suficientes en los días D-2, D-1 y D → racha 3;
  - D sin completar (1 log) → racha 2 y `today_count = 1`;
  - D-1 vacío → racha 0 (o 1 si D está cumplido);
  - un log en `2026-12-09 22:30:00+00` con tz `Europe/Madrid` cuenta para el día `2026-12-09`, y uno en `23:30+00` cuenta para el `2026-12-10`.
- [ ] **Step 2:** Ejecutar `npx supabase test db`. Esperado: FAIL.
- [ ] **Step 3:** Implementar la vista y la función: islas de días consecutivos con `day - row_number()`.
- [ ] **Step 4:** `npx supabase db reset && npx supabase test db`. Esperado: PASS.
- [ ] **Step 5:** Commit `feat(db): progreso diario y racha por zona horaria`.

### Task 7: Corrección de respuestas (Dart)

**Files:**
- Create: `lib/features/flashcards/domain/answer_matcher.dart`
- Test: `test/features/flashcards/domain/answer_matcher_test.dart`

**Interfaces:**
- Produces:
  - `String normalizeAnswer(String input)`: minúsculas; quita tildes y diacríticos; convierte guiones en espacio; elimina el resto de puntuación, incluidos los apóstrofos; colapsa espacios; quita al inicio un `a ` / `an ` / `the ` / `to `.
  - `enum MatchKind { exact, typo, none }`
  - `class MatchResult { const MatchResult(this.kind, [this.matched]); final MatchKind kind; final String? matched; }` (`matched` es el texto aceptado original)
  - `MatchResult matchTyped(String input, List<String> accepted)`: `exact` si la forma normalizada coincide con alguna aceptada; `typo` si la distancia de Levenshtein es 1 y la aceptada normalizada tiene ≥ 5 letras; si no, `none`.
  - `MatchResult matchSpoken(List<String> alternatives, List<String> accepted)`: `exact` si cualquier alternativa coincide de forma exacta; nunca `typo`.

- [ ] **Step 1:** Tests:
  - `normalizeAnswer('  The Dog. ') == 'dog'`, `('to run') == 'run'`, `('Ice-cream!') == 'ice cream'`, `("don't") == 'dont'`, `('café') == 'cafe'`;
  - `matchTyped('car', ['car','automobile']).kind == exact`;
  - `matchTyped('automobile', ['car','automobile']).matched == 'automobile'`;
  - `matchTyped('hapy', ['happy']).kind == typo`;
  - `matchTyped('cat', ['car']).kind == none` (palabra corta);
  - `matchTyped('colour', ['color','colour']).kind == exact`;
  - `matchSpoken(['the dogs','the dog'], ['dog']).kind == exact`;
  - `matchSpoken(['dock'], ['dog']).kind == none`.
- [ ] **Step 2:** `flutter test test/features/flashcards/domain/answer_matcher_test.dart`. Esperado: FAIL (no existe).
- [ ] **Step 3:** Implementar. Levenshtein con dos filas; los diacríticos se quitan con un mapa de caracteres latinos acentuados (sin dependencias).
- [ ] **Step 4:** Repetir el comando. Esperado: PASS.
- [ ] **Step 5:** Commit `feat(domain): corrección de respuestas tolerante`.

### Task 8: Calificación y planificador FSRS (Dart)

**Files:**
- Create: `lib/features/flashcards/domain/grading.dart`
- Create: `lib/features/flashcards/domain/card_progress.dart`
- Create: `lib/features/flashcards/domain/fsrs_scheduler.dart`
- Test: `test/features/flashcards/domain/grading_test.dart`, `test/features/flashcards/domain/fsrs_scheduler_test.dart`

**Interfaces:**
- Consumes: `MatchKind` (Task 7).
- Produces:
  - `enum ReviewRating { again(1), hard(2), good(3), easy(4); const ReviewRating(this.value); final int value; }`
  - `enum AnswerMode { text, voice }`
  - `ReviewRating gradeAnswer({required MatchKind match, required AnswerMode mode, required int attempt, bool userOverride = false})`
  - `enum CardPhase { learning, review, relearning }` (con `name` igual al texto de la BD)
  - `class CardProgress { conceptId, stability (double?), difficulty (double?), due (DateTime), phase (CardPhase), step (int?), reps (int), lapses (int), lastReview (DateTime?) }` con `CardProgress.newCard(int conceptId, DateTime now)`
  - `class FsrsScheduler { FsrsScheduler({bool enableFuzzing = true}); CardProgress review(CardProgress card, ReviewRating rating, DateTime now); }`: traduce a y desde los tipos del paquete `fsrs` (leer su README para la API de la versión instalada); `reps` y `lapses` los gestiona este adaptador: `reps + 1` siempre y `lapses + 1` cuando hay `again` en fase `review`.

- [ ] **Step 1:** Tests de `gradeAnswer`:
  - `(exact, text, 1) → good`; `(typo, text, 1) → hard`;
  - `(exact, voice, 1) → good`; `(exact, voice, 2) → hard`;
  - `(none, text, 1) → again`; `(none, voice, 2) → again`;
  - `(none, voice, 1, userOverride: true) → good`; `(none, voice, 2, userOverride: true) → hard`.
- [ ] **Step 2:** Tests de `FsrsScheduler(enableFuzzing: false)` con `now` fijo `DateTime.utc(2026,12,9,10)`:
  - tarjeta nueva + `good` → `due.isAfter(now)`, `reps == 1`, `lastReview == now`;
  - tarjeta en `review` + `again` → `phase == relearning` y `lapses` sube 1;
  - con la misma entrada dos veces → mismo resultado (determinista);
  - `good` deja un `due` posterior al de `hard` en la misma tarjeta.
- [ ] **Step 3:** `flutter test test/features/flashcards/domain/`. Esperado: FAIL.
- [ ] **Step 4:** Implementar los tres archivos.
- [ ] **Step 5:** Ejecutar `flutter test && flutter analyze`. Esperado: todo PASS y `No issues found!`.
- [ ] **Step 6:** Commit `feat(domain): calificación automática y adaptador FSRS`.

---

## Verificación final del Plan 1

- `npx supabase db reset && npx supabase test db` → todos los tests pgTAP en PASS.
- `flutter analyze && flutter test && flutter build web` → sin problemas, todos en verde y build correcto.
- CI en verde tras hacer push (si se configura el remoto en GitHub).
