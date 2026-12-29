# Plan 3b — capa de juego Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Añadir a la app jugable del 3a la capa de juego: XP y niveles, combo, sonidos silenciables, sellos de oro, pasaporte de logros, ranking semanal (con opción de ocultarse) y vehículos/colores desbloqueables validados en servidor.

**Architecture:** Las reglas de XP, combo, niveles y desbloqueos son lógica pura en `lib/features/game/domain/` (TDD). El cliente calcula el XP de la sesión y lo envía a `finish_session`, que lo acota, lo guarda en la sesión, evalúa logros en el servidor y devuelve los nuevos. El ranking, el XP total y los sellos de oro se leen con RPC `security definer` que solo exponen @nick, vehículo y XP semanal.

**Tech Stack:** Flutter 3.47.9 / Dart 3.13, Riverpod 3.5, go_router 18, supabase_flutter 2.18, `audioplayers` (nuevo), Supabase/Postgres con pgTAP.

**Spec:** `docs/superpowers/specs/2026-12-10-plan-3-app-design.md` (sección Plan 3b y «XP/niveles/logros») y las reglas aceptadas de `docs/superpowers/specs/2026-12-09-plan-3-app-notas.md` («Propuestas mías aceptadas»). Parte de la rama del 3a (`feat/plan-3-app`, PR #2).

## Global Constraints

- Todo lo de Global Constraints del plan 3a sigue vigente (paleta, 80 columnas, `very_good_analysis`, `new(...)`, migraciones nuevas sin editar las aplicadas, `search_path=''`).
- **XP por respuesta** (notas aceptadas, sin bonus de objetivo diario): acierto exacto al 1.er intento 10; acierto con errata 5; acierto en el reintento 5; cada respuesta fallada 2 («por intentarlo»); +5 la primera vez que se responde una palabra nueva (`kind == 'new'`). «Me ha entendido mal» = acierto exacto. `NothingHeard` no puntúa.
- **Combo** = aciertos seguidos (primer intento o reintento); un fallo lo pone a 0. Multiplicador sobre el XP de ese acierto: ×2 cuando el combo (contando este acierto) es ≥ 5; ×3 cuando es ≥ 10. El +5 de palabra nueva no se multiplica.
- **Niveles:** XP total para alcanzar el nivel n = `round(100 · (n − 1)^1.73)` (nivel 1 = 0, 2 = 100, 3 = 332, 5 = 1.100, 10 = 4.475). Nivel máximo 99.
- **Logros (18 códigos fijos):** `streak_3`, `streak_7`, `streak_30`, `streak_100`; `learned_50`, `learned_250`, `learned_1000`; `sea_A1`, `sea_A2`, `sea_B1`, `sea_B2`, `sea_C1` (todas las palabras del mar aprendidas); `combo_10`, `combo_25`; `first_voice` (primera sesión terminada en voz); `ranking_winner` (1.º de una semana terminada con XP > 0); `first_city` (primera isla en fase ciudad); `archipelago_done` (todas las islas de un archipiélago en ciudad).
- **Desbloqueos:** submarino = logro `streak_7`; tren = nivel 10; colores especiales `gold` (#E0B000, nivel 5) y `night` (#1B1B3A, logro `streak_30`). Barco, avión, globo y los 6 colores del 3a, libres.
- **Semana del ranking:** de lunes 00:00 a domingo 23:59 en `Europe/Madrid` para todos; cuenta el `finished_at` de la sesión.
- **Ranking:** muestra solo @nick, vehículo, color y XP de la semana; quien se oculta no aparece a los demás (se ve a sí mismo marcado «oculto»).
- **Sonidos:** acierto, fallo y subida de nivel; activados por defecto; interruptor «Sonidos» en Perfil (`Prefs.soundOn`). Ficheros WAV propios generados por script (sin recursos de terceros).
- **Navegación:** Mapa · Progreso · Ranking · Logros · Perfil.

## Review Focus

1. **`finish_session` llamada dos veces** (reintento de red tras un éxito que no llegó) → el XP y los logros no se duplican; la segunda llamada devuelve una lista vacía (Task 3: pgTAP).
2. **Cambio de semana** (sesión terminada el domingo 23:30 en Madrid frente al lunes 00:30) → cuenta en su semana correcta (Task 4: pgTAP con `finished_at` en UTC 22:30 y 23:30 del domingo).
3. **Vehículo o color bloqueado guardado por la API** (saltándose la app) → rechazado con `42501`; los ya desbloqueados se guardan (Task 4: pgTAP).
4. **XP enviado desorbitado** (cliente modificado) → se acota a `p_cards · 45` y nunca es negativo (Task 3: pgTAP).
5. **Sonido sin interacción previa o bloqueado por el navegador** → nunca lanza ni bloquea la sesión; silenciado → no llama al reproductor (Task 6: test con reproductor que lanza).

---

## Mapa de ficheros

```
supabase/migrations/20261212000001_game_xp_achievements.sql
supabase/migrations/20261212000002_game_ranking_unlocks.sql
supabase/tests/database/11_game_xp.test.sql · 12_game_ranking.test.sql
assets/sounds/{correct.wav, wrong.wav, level_up.wav} · tool/make_sounds.dart
lib/features/game/domain/{xp.dart, levels.dart, achievements.dart, unlocks.dart}
lib/features/game/data/{game_repository.dart, game_sounds.dart}
lib/features/game/presentation/{ranking_screen.dart, passport_screen.dart, level_badge.dart}
lib/features/session/domain/{session_engine.dart, session_summary.dart}           (modificar)
lib/features/session/data/session_repository.dart                                 (modificar)
lib/features/session/presentation/{session_screen.dart, journal_screen.dart, postcard.dart} (modificar)
lib/features/profile/{domain/vehicle.dart, presentation/*}                        (modificar)
lib/features/map/presentation/map_screen.dart · lib/core/{router.dart, prefs.dart} · lib/main.dart (modificar)
```

---

### Task 1: Dominio — XP, combo y niveles

**Files:**
- Create: `lib/features/game/domain/xp.dart`, `lib/features/game/domain/levels.dart`, `test/features/game/domain/xp_test.dart`, `test/features/game/domain/levels_test.dart`

**Interfaces:**
- Produces:
  - `enum AnswerResult { exact, typo, wrong }`.
  - `class SessionScore { int get xp; int get combo; int get bestCombo; int add({required AnswerResult result, required int attempt, required bool isNew}); }` — `add` devuelve el XP de esa respuesta y actualiza combo/mejor combo. `isNew` solo suma +5 si es la primera respuesta a esa palabra (el llamante pasa `isNew && attempt == 1`).
  - `int xpForLevel(int level)`, `int levelForXp(int xp)`, `({int level, int into, int needed}) levelProgress(int xp)` (`into` = XP dentro del nivel, `needed` = XP del nivel al siguiente).
- [ ] **Step 1: Write the failing tests:**
  - exacto 1.er intento → 10; errata → 5; reintento acertado → 5; fallo → 2; exacto nueva → 15; fallo nueva → 7.
  - cinco exactos seguidos → XP `10+10+10+10+20 = 60`, `combo == 5`; diez seguidos → el 10.º vale 30; un fallo pone `combo` a 0 y `bestCombo` se conserva.
  - combo ×2 con palabra nueva: el 5.º exacto nuevo vale `20 + 5 = 25`.
  - `xpForLevel(1) == 0`, `xpForLevel(2) == 100`, `xpForLevel(3) == 332`, `xpForLevel(5) == 1100`, `xpForLevel(10) == 4475`; `levelForXp(0) == 1`, `levelForXp(99) == 1`, `levelForXp(100) == 2`, `levelForXp(1 << 30) == 99`; `levelProgress(150) == (level: 2, into: 50, needed: 232)`.
- [ ] **Step 2:** `flutter test test/features/game` → FAIL (no existe).
- [ ] **Step 3: Implement.**
- [ ] **Step 4:** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat(game): XP, combo y niveles`

### Task 2: Dominio — logros y desbloqueos

**Files:**
- Create: `lib/features/game/domain/achievements.dart`, `lib/features/game/domain/unlocks.dart`, tests en `test/features/game/domain/`
- Modify: `lib/features/profile/domain/vehicle.dart` (colores `gold` #E0B000 y `night` #1B1B3A con `freeAtStart: false`; los 6 actuales `true`)

**Interfaces:**
- Produces:
  - `class Achievement { String code; String title; String description; IconData icon; }` y `const achievements = <Achievement>[...]` con los 18 códigos de Global Constraints, en ese orden; `Achievement? achievementByCode(String)`. Títulos en español (p. ej. `streak_7` «Una semana a bordo», `sea_A1` «Mar A1 completo», `ranking_winner` «Capitán de la semana»).
  - `bool isVehicleUnlocked(Vehicle v, {required int level, required Set<String> earned})`, `bool isColorUnlocked(VehicleColor c, {required int level, required Set<String> earned})`, `String? unlockHint(Object vehicleOrColor)` («logro: Una semana a bordo», «Nv 10», «Nv 5»…).
- [ ] **Step 1: Write the failing tests:** 18 códigos únicos y en orden; `achievementByCode('nope') == null`; submarino bloqueado sin `streak_7` y libre con él; tren bloqueado en nivel 9 y libre en 10; `gold` en nivel 5; `night` con `streak_30`; barco/avión/globo y los 6 colores libres siempre; `VehicleColor.fromDb('gold') == VehicleColor.gold`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** `flutter test && flutter analyze` → PASS. Ajustar `VehiclePicker` (Task 16 del 3a) para recibir `isLocked` y `lockLabel` como funciones (por defecto, las reglas del 3a) y que sus tests sigan en verde.
- [ ] **Step 5: Commit** `feat(game): logros y desbloqueos`

### Task 3: BD — XP de la sesión y logros

**Files:**
- Create: `supabase/migrations/20261212000001_game_xp_achievements.sql`, `supabase/tests/database/11_game_xp.test.sql`
- Modify: `supabase/tests/database/08_sessions.test.sql` solo si llama a `finish_session` con la firma vieja (cambiar a la nueva sin tocar lo que prueba).

**Interfaces:**
- Produces:
  - `practice_sessions` + `xp int not null default 0 check (xp >= 0)`, `best_combo int not null default 0`, `mode text check (mode in ('text','voice'))` nulo.
  - Tabla `user_achievements(user_id uuid fk auth.users on delete cascade, code text check (code ~ '^[a-z0-9_]+$'), earned_at timestamptz default now(), pk(user_id, code))`; RLS: select propio; sin escritura para clientes.
  - `finish_session(p_id uuid, p_cards int, p_first_try_correct int, p_recovered int, p_failed int, p_xp int, p_best_combo int, p_mode text) returns table(code text)` (se elimina la de 5 parámetros). Solo actúa si `finished_at is null`; guarda `xp = least(greatest(p_xp, 0), p_cards * 45)`; después llama a `public.award_achievements(v_uid, p_best_combo)` y devuelve los códigos nuevos. Segunda llamada → 0 filas y nada cambia.
  - `award_achievements(p_uid uuid, p_best_combo int) returns setof text` (interna, sin execute para clientes): inserta con `on conflict do nothing` los logros cuyo criterio se cumple (rachas con `get_streak` del usuario —calcular con la misma lógica, sin `auth.uid()`—; aprendidas = `card_states.phase = 'review'`; mares, `first_city`, `archipelago_done` con los criterios de fase del 3a: ciudad = todas dominadas; `combo_10/25` con `p_best_combo`; `first_voice` si existe una sesión terminada con `mode='voice'`; `ranking_winner` lo da la Task 4) y devuelve solo los insertados.
  - `get_player() returns table(xp_total int, xp_week int, achievements text[])` (security definer, solo del usuario actual; semana según Global Constraints).
- [ ] **Step 1: Write the failing test** `11_game_xp.test.sql` (seed de 132 palabras ya cargado; usuarios con `tests.create_user`):
  - `finish_session(..., p_xp => 120, p_best_combo => 10, p_mode => 'voice')` devuelve `{combo_10, first_voice}` (ordenado) y guarda `xp = 120`.
  - segunda llamada idéntica → 0 filas; `sum(xp)` sigue en 120; `user_achievements` sin duplicados (Review Focus 1).
  - `p_xp => 100000` con `p_cards => 10` → 450; `p_xp => -5` → 0 (Review Focus 4).
  - 50 `card_states` en `review` → `learned_50`; todas las palabras A1 del seed en `review` con `stability >= 21` → `sea_A1`, `first_city`, `archipelago_done`.
  - 3 días seguidos con sesión terminada → `streak_3`.
  - `get_player()` como A → `xp_total` = suma de sus sesiones; B no ve nada de A; `authenticated` no puede ejecutar `award_achievements` (`42501`) ni insertar en `user_achievements` (`42501`).
- [ ] **Step 2:** `npx supabase test db` → FAIL en 11.
- [ ] **Step 3: Implement** la migración.
- [ ] **Step 4:** `npx supabase test db` → todo PASS.
- [ ] **Step 5: Commit** `feat(db): XP de sesión y logros`

### Task 4: BD — ranking semanal, ocultarse, desbloqueos y sellos de oro

**Files:**
- Create: `supabase/migrations/20261212000002_game_ranking_unlocks.sql`, `supabase/tests/database/12_game_ranking.test.sql`

**Interfaces:**
- Produces:
  - `profiles.hide_from_ranking boolean not null default false`; el check de `vehicle_color` admite además `gold` y `night`.
  - Trigger `before update of vehicle, vehicle_color on profiles` que llama a `public.vehicle_allowed(user_id, vehicle, vehicle_color)` (reglas de Global Constraints, con nivel calculado de `sum(practice_sessions.xp)` y la misma fórmula de nivel en SQL) y lanza `42501` si no.
  - `get_weekly_ranking(p_week_start date default null) returns table(rank int, nickname text, vehicle text, vehicle_color text, xp int, is_me boolean, hidden boolean)`: usuarios con nick y XP > 0 en la semana; los ocultos solo aparecen a sí mismos; empates por quién llegó antes (menor `max(finished_at)`).
  - `award_achievements` (Task 3) añade `ranking_winner` si el usuario fue 1.º (contando también a los ocultos) de alguna semana ya terminada.
  - `get_gold_stamps() returns table(concept_id bigint, prompt text, answer text, cefr text, mastered_at timestamptz)`: palabras propias con `phase='review' and stability >= 21`, `mastered_at = last_review`, más recientes primero.
- [ ] **Step 1: Write the failing test** `12_game_ranking.test.sql`:
  - A 300 XP y B 200 XP esta semana → A ve `(1, A, …, is_me true)` y `(2, B, …)`; con `hide_from_ranking` de B, A ya no ve a B y B se ve `hidden = true`.
  - sesión de C terminada el domingo 22:30 UTC (23:30 Madrid) cuenta en esa semana y otra el domingo 23:30 UTC (lunes 00:30 Madrid) en la siguiente (Review Focus 2).
  - el ranking no devuelve correo ni `user_id` (`columns_are` del resultado).
  - A con 0 XP intenta `vehicle='train'` → `42501`; tras sesiones con ≥ 4475 XP → permitido; `vehicle_color='night'` sin `streak_30` → `42501` (Review Focus 3).
  - `ranking_winner` para A al terminar una sesión la semana siguiente a ganar.
  - `get_gold_stamps()` devuelve solo las dominadas propias.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** `npx supabase test db` → PASS.
- [ ] **Step 5: Commit** `feat(db): ranking semanal, desbloqueos y sellos de oro`

### Task 5: Sesión — puntuación, sellos de oro y cierre con logros

**Files:**
- Modify: `session_engine.dart`, `session_summary.dart`, `session_repository.dart`, `test/helpers/fakes.dart`, `test/features/session/domain/session_engine_test.dart`, `test/features/session/presentation/journal_screen_test.dart` (solo la firma de `finish`)

**Interfaces:**
- Consumes: `SessionScore`, `AnswerResult` (Task 1); `finish_session` de 8 parámetros (Task 3).
- Produces:
  - `SessionEngine`: `int get xp`, `int get combo`, `int? get lastXp` (XP de la última respuesta confirmada, para el «+N XP»). La puntuación se suma en `next()` (tras un posible «Me ha entendido mal»), una vez por respuesta.
  - `SessionSummary` + `xp`, `bestCombo`, `mode` (modo de la mayoría de respuestas; `voice` si hubo alguna por voz) y `goldStamps: List<SessionCard>` (tarjetas cuyo `ReviewRecord.next` queda en `review` con `stability >= 21` y antes no lo estaba).
  - `SessionRepository.finish(String sessionId, SessionSummary s) → Future<List<String>>` (códigos nuevos).
- [ ] **Step 1: Write the failing tests:** exacto+errata+fallo-y-recuperada → `xp == 10 + 5 + 2 + 5`; combo y `bestCombo` tras 6 aciertos; override en voz puntúa 10; `NothingHeard` no puntúa; una palabra con estado previo `review` y `stability` 30 acertada → en `goldStamps` solo si antes tenía `stability < 21`; `summary.mode == AnswerMode.voice` con una respuesta por voz.
- [ ] **Step 2:** FAIL. **Step 3:** Implement (SupabaseSessionRepository envía `p_xp`, `p_best_combo`, `p_mode` y lee la lista de `code`). **Step 4:** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat(session): XP, combo y sellos de oro en la sesión`

### Task 6: Sonidos de juego silenciables

**Files:**
- Create: `tool/make_sounds.dart` (genera los 3 WAV: senos cortos, 16 bit, 22 050 Hz, < 30 KB cada uno), `assets/sounds/*.wav`, `lib/features/game/data/game_sounds.dart`, `test/features/game/data/game_sounds_test.dart`
- Modify: `pubspec.yaml` (`audioplayers`, sección `assets`), `lib/core/prefs.dart` (`bool get soundOn` por defecto `true`, `setSoundOn`)

**Interfaces:**
- Produces: `enum GameSound { correct, wrong, levelUp }`; `abstract interface class SoundPlayer { Future<void> play(String asset); }`; `class GameSounds { GameSounds(SoundPlayer, Prefs); Future<void> play(GameSound s); }` (no llama si `!prefs.soundOn`; captura cualquier excepción); `gameSoundsProvider`.
- [ ] **Step 1: Write the failing tests:** con sonido activado `play(correct)` → el reproductor recibe `sounds/correct.wav`; desactivado → nada; un reproductor que lanza → `play` termina sin error (Review Focus 5); `Prefs.soundOn` por defecto `true`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement; `dart run tool/make_sounds.dart` genera los ficheros (se versionan). **Step 4:** `flutter test && flutter analyze && flutter build web ...` → PASS.
- [ ] **Step 5: Commit** `feat(game): sonidos de acierto, fallo y nivel`

### Task 7: Postal — combo, «+N XP», sonidos y sello de oro

**Files:**
- Modify: `session_screen.dart`, `test/features/session/presentation/session_screen_test.dart`

**Interfaces:**
- Consumes: Task 5 (`xp`, `combo`, `lastXp`), Task 6 (`gameSoundsProvider`).
- Comportamiento: la cabecera muestra «7 / 20 · 140 XP» y, con combo ≥ 2, «🔥 x5» (key `combo`); al confirmar con «Siguiente» aparece «+N XP» brevemente; al revelar suena `correct` o `wrong`. Los sellos de oro se enseñan en el diario (Task 8): la dominada se sabe al calcular FSRS en `next()`.
- [ ] **Step 1: Write the failing tests** (fakes de sesión y un `SoundPlayer` falso): acierto → sonido `correct.wav` y, tras «Siguiente», «10 XP» en la cabecera; fallo → `wrong.wav`; cinco aciertos → `🔥 x5`; con `soundOn = false` → ningún sonido.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat(session): combo y XP en la postal`

### Task 8: Diario — XP, mejor combo, nivel, logros y sellos de oro

**Files:**
- Create: `lib/features/game/data/game_repository.dart` (`GameRepository { Future<PlayerInfo> player(); Future<List<RankingRow>> ranking(); Future<List<GoldStamp>> goldStamps(); Future<void> setHidden(bool); }`, `playerProvider` autoDispose, `PlayerInfo { int xpTotal, xpWeek; Set<String> achievements; int get level }`), `lib/features/game/presentation/level_badge.dart`
- Modify: `journal_screen.dart`, su test, `test/helpers/fakes.dart` (`FakeGameRepository`)

**Interfaces:**
- Consumes: `SessionRepository.finish` → códigos (Task 5), `levelForXp` (Task 1), `achievementByCode` (Task 2), `GameSounds` (Task 6).
- Comportamiento: el diario muestra «+N XP», «Mejor combo», «Nuevos sellos de oro» (postales doradas de `goldStamps`), los logros devueltos por `finish` como sellos del pasaporte («¡Nuevo sello en tu pasaporte!») y, si `levelForXp(xpTotal antes) < levelForXp(xpTotal después)`, «¡Nivel N!» con sonido `levelUp`. Invalida `playerProvider`.
- [ ] **Step 1: Write the failing tests:** cifras de XP y combo; logro `combo_10` → «¡Nuevo sello en tu pasaporte!» y su título; jugador de 90 → 140 XP → «¡Nivel 2!» y sonido `level_up.wav`; sin logros ni subida → nada de eso; `finish` sigue llamándose una sola vez.
- [ ] **Step 2:** FAIL. **Step 3:** Implement (`SupabaseGameRepository` con `get_player`, `get_weekly_ranking`, `get_gold_stamps` y `update profiles set hide_from_ranking`). **Step 4:** `flutter test && flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat(session): XP, nivel y logros en el diario`

### Task 9: Ranking, Logros (pasaporte) y navegación

**Files:**
- Create: `ranking_screen.dart`, `passport_screen.dart`, tests de widgets en `test/features/game/presentation/`
- Modify: `lib/core/router.dart` (rutas `/ranking`, `/passport` en el `StatefulShellRoute`, 5 destinos), `test/core/router_test.dart`, `lib/main.dart`

**Interfaces:**
- Consumes: `GameRepository` (Task 8), `achievements` (Task 2), `VehicleArt`.
- Comportamiento:
  - **Ranking:** «Semana del 8 al 14 de diciembre», «Quedan N días»; filas con posición, vehículo, `@nick` y XP; la propia resaltada en sol; si estoy oculto, aviso «Estás oculto: los demás no te ven»; vacío → «Aún nadie ha navegado esta semana».
  - **Logros = pasaporte:** cuadrícula de 18 sellos (conseguidos en color con su fecha si se conoce; pendientes en gris con su descripción); sección «Sellos de oro» con el número y la lista (palabra → respuesta) de `goldStamps`.
- [ ] **Step 1: Write the failing tests:** ranking pinta filas en orden y resalta `is_me`; oculto → aviso; vacío → mensaje; pasaporte con `{streak_3, combo_10}` → 2 sellos en color (key `stamp-streak_3`) y 16 en gris; sellos de oro: «2 sellos de oro» y sus palabras; la barra inferior tiene 5 destinos en el orden de Global Constraints.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** `flutter test && flutter analyze && flutter build web ...` → PASS.
- [ ] **Step 5: Commit** `feat(game): ranking semanal y pasaporte de logros`

### Task 10: Mapa y Perfil — nivel, desbloqueos, sonidos y ocultarse

**Files:**
- Modify: `map_screen.dart` (barra superior + `LevelBadge` con nivel y barra de XP), `profile_screen.dart`, `identity_widgets.dart`, `onboarding_flow.dart` (sin cambios de reglas: en la primera vez nivel 1 y sin logros), sus tests

**Interfaces:**
- Consumes: `playerProvider` (Task 8), `isVehicleUnlocked`, `isColorUnlocked`, `unlockHint` (Task 2), `Prefs.soundOn` (Task 6).
- Comportamiento: barra superior del mapa «Nv 3» con aro de progreso de nivel; Perfil con «Nivel 3 · 340 XP» y la barra hacia el nivel 4 y barra, selector de vehículo con las reglas de desbloqueo reales (bloqueados con su pista), interruptores «Sonidos» y «Ocultarme del ranking» (este llama a `GameRepository.setHidden`); si el servidor rechaza un vehículo (`42501`), aviso «Aún no lo has desbloqueado».
- [ ] **Step 1: Write the failing tests:** mapa con jugador de 340 XP → «Nv 3»; Perfil: con nivel 10 el tren es elegible, con nivel 9 no y muestra «Nv 10»; «Sonidos» apaga `prefs.soundOn`; «Ocultarme del ranking» llama a `setHidden(true)`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** `flutter test && flutter analyze && npx supabase test db && flutter build web ...` → PASS; manual en Chrome (vista móvil) contra la BD local: sesión → diario con XP y logro → Ranking → Logros → Perfil.
- [ ] **Step 5: Commit** `feat(game): nivel en el mapa y desbloqueos en el perfil`
