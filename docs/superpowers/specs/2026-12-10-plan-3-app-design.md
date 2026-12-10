# Diseño: Plan 3 — la app «El viaje» (3a: app jugable · 3b: capa de juego)

> Sustituye a `2026-12-09-plan-3-app-notas.md` (estilo «cebolla», descartado por el autor).
> El diseño funcional general sigue en `2026-12-09-app-idiomas-design.md`; donde este documento
> lo contradice (objetivo diario, reintentos), manda este.
> Bocetos: `docs/superpowers/mockups/plan-3-viaje/` (fragmentos HTML; se abren en el navegador).

## Intención

GALDI es para el autor y gente cercana (acceso solo por invitación), web móvil primero.
El autor quiere que aprender vocabulario se sienta como **un viaje por un mundo de islas** que
va creciendo con lo que aprendes: un juego ilustrado, no una app de fichas. Debe ser algo
«que no tenga nada que ver» con la propuesta anterior (cebolla morada, panel de juego).
Cada usuario tiene un **@nickname** con el que le ven los demás.

**Éxito:** abrir la app, ver tu mapa y saber al instante dónde estás y qué toca; practicar a diario
sin fricción por voz o texto; ver tus islas pasar de hogueras a ciudades.

## Objetivos

### Plan 3a — app jugable (primero)
- Acceso por invitación, inicio de sesión, recuperar contraseña, cerrar sesión, borrar cuenta.
- Primera vez: @nick + vehículo → nivel de inicio → permiso de micrófono con prueba → mini tutorial.
- Mapa: mares (niveles) → archipiélagos (temas) → islas (lecciones de ~20 palabras) que crecen.
- Ficha de isla, «Practicar aquí», botón «Practicar» (repaso del día) y «Personalizar».
- Sesión con tarjeta-postal, voz o texto, reintento de fallos dentro de la sesión.
- Diario de viaje al terminar, racha (sin objetivo diario), pestaña Progreso, Perfil y ajustes.
- Despliegue en GitHub Pages contra un proyecto Supabase en la nube + keep-alive.

### Plan 3b — capa de juego (después)
XP y niveles de jugador, combo, sonidos de juego silenciables, sellos de oro como colección,
pasaporte de logros, ranking semanal, vehículos y colores desbloqueables, ocultarse del ranking.

## No-objetivos
Objetivo diario (eliminado por el autor) · recordatorios · offline · apps nativas · otras actividades ·
mascota/personaje · motor de videojuegos · animaciones elaboradas (solo transiciones sencillas en 3a).

## Anti-objetivos
- Mapa confuso: no saber dónde estás o qué toca.
- Que la sesión se alargue sin fin (por eso un máximo de un reintento por palabra).
- Que un fallo del micrófono (no oye nada) penalice.
- Exponer datos de otros usuarios más allá de @nick, vehículo y XP semanal (3b).
- Islas que se reordenan solas cuando se añade vocabulario.

## Restricciones
- Plan gratuito de Supabase; Flutter web en GitHub Pages; repo público sin datos personales.
- Todo lo de Plan 1 se respeta: escritura de progreso solo vía RPC, RLS, `search_path=''`.
- Las migraciones existentes no se editan: los cambios van en migraciones nuevas.
- **No hay vocabulario real** hasta el Plan 2: el 3a trabaja con un vocabulario de muestra.

## Enfoques considerados
| Opción | Pros | Contras |
|---|---|---|
| **A. 3a app jugable → 3b capa de juego (elegido)** | Se usa pronto; el juego se monta sobre algo probado; lo arriesgado (voz en navegador, FSRS) se prueba primero | Primeras versiones menos vistosas |
| B. Todo en un plan | Sale completo de una vez | Plan enorme; nada probable hasta el final |
| C. Juego primero con datos falsos | Se ve pronto el aspecto final | Construir sobre algo que no funciona; riesgos al final |

Elegido por el autor: **A**.

## Decisiones del autor

**Estilo.** Gamificado e ilustrado, **plano geométrico**, paleta **azul océano + amarillo sol**
(azules profundos y turquesa; acentos amarillo/naranja), **sin mascota**. Tema claro/oscuro según el
móvil. Se mantiene todo lo de juego decidido antes (XP, niveles, logros, combo, ranking semanal,
sonidos silenciables) — en 3b.

**Mapa = pantalla de inicio.**
- **Mar = nivel** (A1…C1), cada uno con su paisaje: A1 tropical, A2 costa, B1 bosque, B2 nieve, C1 volcán.
- **Archipiélago = tema** dentro de un mar (p. ej. «Comida» del mar A2).
- **Isla = lección de ~20 palabras** del tema y nivel, de más a menos frecuente.
- **Los mares no son del mismo tamaño** (decisión del autor): cada nivel tiene distinta cantidad de
  palabras (A1 pocas, C1 muchas), así que unos mares tienen muchos más archipiélagos e islas que otros.
  El tamaño sale del vocabulario: ni el nº de archipiélagos por mar ni el de islas por archipiélago es
  fijo, un tema puede no existir en algún mar, y el último trozo de un tema puede tener menos de 20 palabras.
- Todo abierto; el mapa marca **«tu siguiente destino»**. Desplazamiento vertical.
- Cada isla muestra un aro de progreso, un número naranja con palabras por repasar y estrella si está
  completa. **Sus construcciones crecen con tu progreso en ella:** hoguera → cabañas → casas → edificios → ciudad.
- Tu vehículo aparece donde practicaste por última vez.
- Tocar una isla abre una **ficha** (hoja inferior): nombre, archipiélago y mar, palabras aprendidas/total,
  por repasar, por descubrir, «Practicar aquí» y «Personalizar».
- Botón flotante amarillo **«Practicar»** = repaso del día de todo, con tu último nº de tarjetas y modo.

**Lección.** La primera visita a una isla enseña sus palabras nuevas; volver repasa las suyas que toquen.

**Tarjeta = postal** con la ilustración de la isla y un hueco para el sello.
- Arriba: cerrar, barra de progreso, contador «7 / 20».
- Palabra en español con nivel · tema · tipo y pista si es ambigua. «Dilo en inglés».
- Modo voz: **botón de micrófono rectangular redondeado grande** («Pulsa y habla · Te escucho en inglés»),
  que al escuchar se vuelve amarillo con «Escuchando…»; debajo, **«Escribir» y «No lo sé»**, dos botones
  del mismo tamaño.
- Al corregir siempre: audio de la palabra en inglés, transcripción fonética, ejemplo con traducción;
  se pasa con **«Siguiente»** (nunca automático). Acierto: sello en la postal. Fallo: respuesta correcta
  y «Has dicho “…”»; en voz, «Me ha entendido mal (era correcto)».

**Fallos dentro de la sesión.**
- 1.er fallo (incluye «No lo sé»): se enseña la respuesta y la palabra **vuelve ~3 tarjetas después**
  (al final si quedan menos de 3).
- 2.º fallo: se enseña la respuesta y **no vuelve** en esa sesión; queda en el diario como fallada.
- **Para FSRS solo cuenta el primer intento.** El reintento no cambia la programación.
- Voz: si el reconocedor **no capta nada**, se repite sin penalizar; si entiende otra palabra, es fallo.

**Racha.** Sin objetivo diario: un día cuenta si **terminas al menos una sesión** (lección o práctica).

**Resumen = diario de viaje**: página de cuaderno con las postales de la sesión, cifras y
«Repasar las falladas». **Logros = pasaporte con sellos** (3b).

**Progreso (pestaña):** palabras aprendidas por nivel y calendario de racha.

**@nickname.** Único, 3–20 caracteres `[A-Za-z0-9_]`, sin distinguir mayúsculas; se elige al entrar
la primera vez y se cambia cuando quieras en Perfil; el anterior queda libre al momento; se bloquean
solo palabras reservadas básicas (admin, galdi, soporte, support, moderador, root, system…), sin filtro de insultos.

**Vehículo (avatar).** Barco de vela, avión y globo libres desde el principio; submarino, tren y colores
especiales se desbloquean con logros o niveles (3b). Se ve en el mapa, el perfil y el ranking junto al @nick.

**Primera vez:** @nick + vehículo → nivel de inicio → permiso de micrófono con prueba «di *hello*» →
mini tutorial (2–3 pantallas: mapa, postal, sellos).

**Sellos de oro (3b):** una palabra dominada gana sello de oro y entra en tu colección.
**Ranking (3b):** XP de la semana, visible para todos con opción de ocultarse en Ajustes.
**XP/niveles/logros (3b):** según `2026-12-09-plan-3-app-notas.md` (aceptado por el autor), salvo:
sin bonus de objetivo diario; el logro de objetivo diario se sustituye por «primera isla ciudad» y
«archipiélago completo».

## Decisiones mías (corregibles)

### Reglas de juego (3a)
- **«Aprendida»** = tarjeta en fase `review` de FSRS. **«Dominada» (sello de oro)** = fase `review` y
  `stability >= 21` días.
- **Lección hecha** = todas sus palabras vistas al menos una vez.
- **Fases de la isla:** hoguera (nada visto) → cabañas (lección hecha) → casas (≥ 50 % aprendidas) →
  edificios (≥ 75 % aprendidas) → ciudad (todas dominadas). Estrella = ciudad.
- El progreso de una palabra es global: si una palabra está en dos islas, cuenta en ambas.
- **Siguiente destino:** la primera isla sin lección hecha, recorriendo desde el mar del nivel de inicio,
  archipiélagos en su orden (`topics.sort_order`) e islas en su orden; si el mar está completo, el siguiente.
- **«Practicar» (repaso del día):** vencidas → muy falladas → nuevas de tu siguiente destino, hasta N.
  N y modo = los de tu última sesión (primera vez: 20, voz). «Personalizar» permite nº de tarjetas
  (10/20/30/50), niveles, temas, tipos de palabra y modo, como en el Plan 1.
- **Sesión de isla:** sus vencidas primero y luego sus nuevas, sin límite N (máx. ~20 + reintentos).
- **Calificación del primer intento:** exacta → good; errata → hard; fallo/«No lo sé» → again;
  «Me ha entendido mal» → good. (Desaparece «acierto al 2.º intento → hard».)
- **Sesión abandonada:** lo respondido se guarda (cada respuesta se registra al momento), pero no
  cuenta para la racha.
- **Reintentos** no llaman a `record_review`; se guardan en la sesión para el diario (y para XP en 3b).
- «Repasar las falladas» lanza una sesión nueva con esas tarjetas (ya cargadas en el cliente);
  sus respuestas sí se registran (es otra sesión).
- Navegación en 3a: **Mapa · Progreso · Perfil**; 3b añade **Ranking** y **Logros**.
- **Moverse por un mapa largo** (mares de tamaños muy distintos): al abrir, el mapa se centra en tu
  siguiente destino; un botón de **brújula** abre la lista de mares (A1…C1, con su % y nº de islas) para
  saltar a cualquiera, y vuelve a tu destino. Cada mar muestra en su cabecera su progreso
  (p. ej. «Mar A2 · 140 / 900 palabras · 45 islas»). El mapa se construye por mar bajo demanda, no entero.
- **Rango de lección:** islas de 20 palabras; si el último trozo de un tema queda con menos de 8, se
  une a la isla anterior (islas de 8 a 27 palabras).
- Sonidos de juego, combo y XP visibles: 3b. En 3a solo el audio de la palabra (TTS).

### Base de datos (migraciones nuevas, con pgTAP)
- **Nickname y vehículo en `profiles`:** `nickname text` (nulo hasta el onboarding) con check
  `^[A-Za-z0-9_]{3,20}$`, índice único sobre `lower(nickname)`, y check contra una lista de
  reservados (función inmutable o tabla `reserved_nicknames`). `vehicle text not null default 'boat'`
  con check en (`boat`,`plane`,`balloon`,`submarine`,`train`), `vehicle_color text` de una paleta fija.
  Se elimina `display_name` (sin uso) y `reminder_time`. RPC `nickname_available(p text) returns boolean`
  (security definer, solo dice libre/ocupado/inválido; no lista usuarios). En 3a, el cliente solo
  ofrece los vehículos libres; el bloqueo real de vehículos ganados se valida en servidor en 3b.
- **Sin objetivo diario:** se eliminan `profiles.daily_goal`, `daily_goal_history`, sus triggers y la
  vista basada en objetivo; `get_streak()` pasa a devolver `(current_streak int, practiced_today boolean)`
  contando días locales (tz del perfil) con al menos una sesión terminada. Hoy sin practicar no rompe
  la racha hasta que acaba el día.
- **Sesiones:** tabla `practice_sessions(id uuid pk, user_id, kind ('lesson'|'review'|'custom'|'retry'),
  lesson_id null, started_at, finished_at null, cards int, first_try_correct int)`; RPC
  `start_session(...)` y `finish_session(p_id, ...)` (solo dueño; idempotente). `record_review` recibe
  opcionalmente `p_session_id`.
- **Lecciones (islas):** `topics.sort_order int` y `topics.icon text`; tabla `lessons(id, topic_id, target_lang, cefr, ord)`
  y `lesson_concepts(lesson_id, concept_id, ord)`, contenido de solo lectura. Las genera una función de
  mantenimiento (no ejecutable por clientes) que trocea cada tema × nivel en grupos de 20 por
  `freq_rank` (con la regla de rango de lección) y **solo añade** islas nuevas al final para palabras que no estuvieran ya asignadas
  (las islas existentes no se reordenan).
- **Fonética:** `lexemes.ipa text` nulo (lo rellenará el Plan 2); la app lo muestra si existe.
- **Lectura del mapa:** RPC `get_map(p_source, p_target)` que devuelve por isla: mar, tema (nombre
  en el idioma base), orden, total, vistas, aprendidas, dominadas, por repasar; más el siguiente destino
  y la última isla practicada. RPC `build_lesson_session(p_lesson_id, ...)` con la misma forma de salida
  que `build_session`, que se amplía con `ipa` y el id de lección/isla de cada tarjeta.
- Tests pgTAP para todo lo anterior, RLS incluida (nadie ve el nick, sesiones o progreso de otro en 3a).

### App Flutter
- Paquetes: `supabase_flutter`, `flutter_riverpod`, `go_router`, `flutter_svg`, `speech_to_text`
  (Web Speech API: Chrome/Edge/Safari; en Firefox se ofrece solo texto), `flutter_tts`.
- Arquitectura de `lib/` según el diseño general: `core/` (Supabase, router, tema), `features/{auth,
  onboarding, map, session, flashcards, progress, profile}` con `data/`, `domain/`, `presentation/`.
- **Lógica pura con TDD:** cola de sesión con reintento (posición +3, máximo un reintento), fase de
  isla, siguiente destino (si se calcula en cliente), validación de nickname (mismas reglas que la BD).
- **Ilustración:** piezas SVG propias planas (islas, construcciones por fase, decoraciones por mar,
  vehículos, postal) combinadas por la app; un mismo juego de piezas sirve para cualquier tema.
  La ilustración de la postal es la de la isla (fase actual + paisaje del mar). Disposición de islas
  determinista (semilla = id de lección) en zigzag.
- **Cada tema tiene un emblema** (`topics.icon`, p. ej. `food`, `family`, `clothes`) que se dibuja como
  banderín/cartel en sus islas y en la postal, para distinguir archipiélagos sin una escena única por tema.
- En la ficha de isla, «Personalizar» solo cambia el modo (voz/texto); el filtrado por nivel, tema y tipo
  es del «Practicar» general.
- Las invitaciones las envía el autor desde el panel de Supabase (Authentication → Invite user); la app
  tiene la pantalla «crear contraseña» a la que lleva el enlace.
- El 3a se despliega con el vocabulario de muestra; el Plan 2 lo sustituirá por el real (las islas se
  generan de nuevo entonces, antes de que haya progreso real que proteger).
- **Tema:** `ColorScheme` claro y oscuro propios (océano/sol), no `colorSchemeSeed`.
- **Vocabulario de muestra** para desarrollo y pruebas: `supabase/seed.sql` con ~120 conceptos reales
  de A1–A2 en 4–6 temas (6+ islas), con pistas, ejemplos e IPA, escrito a mano por el implementador.
- **Despliegue:** workflow de GitHub Pages (`flutter build web --base-href /GALDI/`), URL y clave
  pública de Supabase por `--dart-define` desde secretos de Actions; keep-alive con cron cada 3 días.
  Pasos manuales del autor: crear el proyecto Supabase (cuenta GitHub `javiierruizz7`), desactivar el
  registro abierto, configurar la URL de redirección de invitaciones y añadir los secretos.

## Cambios a lo ya hecho (requieren permiso explícito al implementar)
- Tests de racha del Plan 1 (`05_streak.test.sql`, y los de `daily_goal_history`) se **reescriben**
  para la nueva regla: el comportamiento que prueban desaparece por decisión del autor.
- Test de dominio «acierto al 2.º intento → hard» (`grading_test.dart`) se **sustituye** por la nueva
  regla de primer intento; `gradeAnswer` deja de recibir `attempt`.

## Verificación
- `flutter test` (dominio + widgets de onboarding, mapa, sesión y diario con repositorios simulados),
  `npx supabase test db`, `flutter analyze`, `flutter build web` en verde, también en CI.
- Prueba manual en el móvil (Chrome Android y Safari iOS): invitación → onboarding → lección de una isla
  con un fallo recuperado y otro doble → diario → racha → isla que cambia de fase.

## Lo que queda al implementador
Dibujo exacto de cada pieza SVG y paisajes por mar, textos de la UI y del tutorial, iconos de la barra
inferior, animaciones sencillas, palabras de la lista de reservados, contenido del vocabulario de muestra.
