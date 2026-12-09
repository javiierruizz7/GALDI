# Diseño: App de idiomas en Flutter (GALDI) — v1 inglés desde español

> **Cambio 2026-12-09:** la v1 pasa a ser **web móvil** (Flutter web, PWA en GitHub Pages).
> Android e iOS nativos quedan para el futuro con el mismo código. Los recordatorios salen de la v1.

## Contexto e intención

App web pensada para móvil, para aprender idiomas, dirigida al autor y gente cercana (público pequeño, sin roles de profesor),
pero preparada para escalar. La primera versión enseña **inglés (A1–C1) a hispanohablantes**
con una actividad de **tarjetas español→inglés**, respondiendo por **voz o texto**,
con **repetición espaciada** que prioriza lo que más se falla y va introduciendo palabras nuevas.
Debe ser ampliable en tres ejes: idioma a aprender, idioma base y tipos de actividad.

**Éxito** = el autor y su entorno la usan a diario, la sesión se arma sola con lo que toca
y la app no da por mal respuestas correctas.

## Objetivos (v1)
- Acceso **solo por invitación** (email + contraseña; ver Operación), perfil y eliminación de cuenta.
- Configurar sesión: nº de tarjetas, filtros por nivel (A1–C1), tópico y tipo de palabra; modo voz o texto.
- Tarjeta: se muestra la palabra en español (+ pista de contexto si es ambigua); el usuario responde en inglés.
  - **Voz**: reconocimiento de voz del navegador (Web Speech API) en inglés; tras 2 intentos fallidos
    de reconocimiento ofrece escribir. Si el navegador no lo soporta (p. ej. Firefox), la sesión
    arranca en modo texto y se avisa.
  - **Texto**: campo de texto con normalización y tolerancia a erratas.
  - Tras responder, **siempre** se pronuncia la palabra en inglés (TTS) y se muestra la respuesta + ejemplo.
- Recomendación con FSRS: repasos vencidos → tarjetas muy falladas → nuevas por frecuencia.
- Progreso guardado en la nube por usuario.
- Estadísticas (palabras aprendidas por nivel/tópico, % aciertos, historial), racha y objetivo diario.
- Diseño optimizado para pantalla de móvil (vertical) e instalable como PWA en la pantalla de inicio.
- Banco de vocabulario A1–C1 grande (objetivo ~6–8k conceptos) con tópicos, niveles y ejemplos.

## No-objetivos (v1)
Modo offline · apps nativas Android/iOS (el código sí será multiplataforma) · recordatorios/notificaciones
push · diseño específico de escritorio (se ve, pero centrado en ancho de móvil) · nivel C2 · otras actividades ·
otros idiomas (solo el modelo preparado) · puntuación fina de pronunciación · roles profesor/grupo ·
monetización · test de nivel (el usuario elige su nivel).

## Anti-objetivos (fracaso aunque “funcione”)
- Marcar mal respuestas válidas (sinónimos, variantes UK/US, artículos, erratas leves).
- Errores de contenido en A1–A2 (lo primero que ve todo el mundo).
- Quedarse bloqueado si el micrófono no entiende.
- Que el proyecto gratuito de Supabase se pause y la app deje de funcionar.

## Restricciones
- Coste cero en operación (plan gratuito de Supabase; hosting en GitHub Pages).
- Solo con conexión (salvo guardar en el navegador la sesión en curso para no perderla si cae la red).
- Web móvil primero: navegadores objetivo Chrome Android y Safari iOS (voz incluida); resto, modo texto.
- Repositorio público: nada de secretos ni datos personales en el código. La URL y la clave pública
  (`anon key`) de Supabase pueden ir en el build web (son públicas por diseño; la seguridad la da RLS).

## Enfoques considerados (backend)
| Opción | Pros | Contras |
|---|---|---|
| **Supabase (elegido)** | Postgres relacional: filtros + progreso + multi-idioma en una consulta; Auth incluido; RLS; plan gratis holgado | Pausa tras 7 días sin actividad → keep-alive programado |
| Firebase | SDK Flutter pulido, no se pausa | Sin joins; filtros limitados; duplicar datos o lógica en cliente |
| PocketBase | Simple, sin límites | Hay que alojar y mantener servidor |

Elegido por el autor: **Supabase**.

## Decisiones del autor
Público: él y gente cercana · Tarjeta solo español→inglés · Vocabulario: fuentes abiertas + IA, hasta C1 ·
Solo online · Web móvil primero, nativas más adelante · Extras v1: estadísticas, racha+objetivo, audio de
la palabra siempre (acierte o no); recordatorios aplazados · Backend: Supabase.

## Diseño técnico (decisiones mías, corregibles)

### Stack
Flutter (Dart) · Riverpod (estado) · go_router · `supabase_flutter` · `fsrs` (paquete Dart) ·
`speech_to_text` (usa Web Speech API en web) · `flutter_tts` (usa `speechSynthesis` en web) · UI en español con intl/ARB
(preparada para más idiomas base). Inglés de referencia en-US; variantes británicas aceptadas como sinónimos.

### Modelo de datos (Postgres, independiente del idioma)
- `languages(code, name)`
- `concepts(id, pos, image_url?)` — el significado, sin idioma.
- `lexemes(id, concept_id, lang, text, is_primary, hint?)` — varias por idioma = respuestas aceptadas;
  `hint` desambigua (p. ej. «banco (de sentarse)»).
- `concept_lang_meta(concept_id, lang, cefr, freq_rank)` — el nivel depende del idioma a aprender.
- `topics(id, slug)`, `topic_names(topic_id, lang, name)`, `concept_topics(concept_id, topic_id)`
- `examples(id, concept_id, lang, text, group_id)` — frases emparejadas por `group_id` entre idiomas.
- `profiles(user_id, display_name, base_lang, daily_goal, reminder_time, tz)`
- `user_courses(user_id, source_lang, target_lang, start_level)`
- `card_states(user_id, concept_id, source_lang, target_lang, activity, stability, difficulty, due, state, reps, lapses, last_review)`
- `review_logs(id, user_id, concept_id, source_lang, target_lang, activity, mode, rating, answer, correct, reviewed_at, ms_elapsed)`
- RLS: contenido solo lectura para autenticados; tablas de usuario solo filas propias.
- Añadir idioma = insertar datos; añadir actividad = nuevo valor de `activity` + módulo en la app.

### Construcción de la sesión (RPC `build_session`)
Parámetros: idiomas, nº tarjetas N, niveles[], tópicos[], pos[]. Orden:
1. Vencidas (`due <= now`), las más atrasadas primero.
2. Con muchos fallos (`lapses` altos / último rating = Again) aunque no venzan, hasta ~20 % de N.
3. Nuevas no vistas que cumplan filtros, por `freq_rank` ascendente, hasta completar N.
Barajado ligero dentro de la sesión. Si las vencidas superan N, solo vencidas.

### Corrección y calificación FSRS (automática)
- Normalización: minúsculas, sin puntuación/espacios extra, ignorar artículos iniciales (a/an/the)
  y «to» en verbos.
- Texto: coincidencia exacta con cualquier lexema aceptado → Good; distancia Levenshtein 1
  (palabras ≥5 letras) → correcto con aviso de errata → Hard; si no → Again.
- Voz: se comparan todas las alternativas que devuelve el reconocedor; acierto al primer intento → Good,
  al segundo → Hard; fallo → Again. Botón «Me ha entendido mal» para que el usuario marque como acierto
  (protege del anti-objetivo).
- Siempre: TTS de la palabra en inglés + respuesta correcta + ejemplo.

### Racha, objetivo, estadísticas
- Objetivo diario = nº de tarjetas (por defecto 20). Racha = días consecutivos con objetivo cumplido
  (zona horaria del perfil). Calculado con vistas SQL sobre `review_logs`.
- Estadísticas: aprendidas (state=review) por nivel y tópico, % aciertos 7/30 días, historial diario.
- (Futuro) Recordatorio diario: notificación local en nativo o web push en la PWA; `profiles.reminder_time`
  se mantiene en el esquema para entonces.

### Arquitectura Flutter
`lib/core` (cliente Supabase, router, tema, errores) · `lib/features/{auth, onboarding, session_setup,
flashcards, stats, settings}` cada una con `data/` (repositorios), `domain/` (modelos, lógica pura:
matcher, scheduler) y `presentation/`. Las actividades implementan una interfaz común
(`Activity`) registrada en un catálogo, para añadir nuevas sin tocar el resto.

### Contenido (pipeline en `tools/content/`, Python)
1. Fuentes: CEFR-J Vocabulary Profile (A1–B2) y Octanove C1 (repo `openlanguageprofiles/olp-en-cefrj`);
   Tatoeba (frases, CC BY). **Verificar licencias** y añadir pantalla de créditos.
2. IA (API de Claude, por lotes): traducción(es) al español, sinónimos/variantes aceptadas en inglés,
   pista de desambiguación, tópico(s), frase de ejemplo ES/EN cuando no haya en Tatoeba.
3. Validación automática (duplicados, campos vacíos) + revisión manual por muestreo, más exhaustiva en A1–A2.
   Reglas de las respuestas aceptadas (las exige el corrector):
   - Verbos sin «to» (*run*, no *to run*): el usuario puede añadir «to» o un artículo y vale igual, pero si la
     respuesta guardada lo lleva, es obligatorio escribirlo.
   - Artículo solo cuando forma parte de la expresión (*a little*, *a few*).
   - Números: además de la palabra (*two*), la forma en cifras (*2*), porque el reconocedor de voz suele devolver cifras.
4. Salida versionada en el repo (JSON/CSV) → seed SQL idempotente para Supabase.

### Operación
- **Acceso solo por invitación:** registro libre desactivado en Supabase Auth («Allow new users to sign up»
  = off, también en `supabase/config.jsonc` con `"enable_signup": false`). El autor invita por email desde el
  panel. La app no tiene pantalla de registro: solo «Iniciar sesión», «Establecer contraseña» (enlace de
  invitación) y «He olvidado mi contraseña». Abrir el registro en el futuro = activar el interruptor + pantalla.
- El correo integrado de Supabase permite muy pocos envíos por hora: suficiente para invitar a unas pocas
  personas. Si se queda corto, configurar un SMTP gratuito.
- Supabase CLI con migraciones en `supabase/migrations/` y entorno local para pruebas.
- Keep-alive: GitHub Actions con cron cada 3 días que hace una consulta ligera.
- Hosting: GitHub Pages (`javiierruizz7.github.io/GALDI`), build con `--base-href /GALDI/` y despliegue
  automático desde `main` con GitHub Actions. Las URLs de redirección de Supabase Auth apuntan a ese dominio.
- Política de privacidad (micrófono) y opción de borrar cuenta incluidas (necesarias también para las
  futuras tiendas).

## Hoja de ruta (fases; el plan detallado lo produce `writing-plans`)
0. Repo, proyecto Flutter web, proyecto Supabase, migraciones base, CI (analyze + test + build web).
1. Pipeline de contenido → dataset A1–C1 cargado.
2. Auth, perfil, onboarding (idiomas, nivel inicial, objetivo), borrar cuenta.
3. Configuración de sesión + RPC `build_session`.
4. Tarjeta en modo texto: matcher, FSRS, guardado de progreso, TTS, resumen de sesión.
5. Modo voz (con detección de soporte del navegador).
6. Estadísticas, racha y objetivo diario.
7. Pulido, PWA instalable, créditos/privacidad, keep-alive, despliegue en GitHub Pages.
8. (Futuro) Recordatorios y apps nativas Android/iOS.

## Verificación
- Tests unitarios Dart: matcher (sinónimos, artículos, erratas), adaptador FSRS, cálculo de racha.
- Tests SQL contra Supabase local: `build_session` respeta filtros, orden y N; RLS impide leer
  progreso ajeno.
- Tests de widget del flujo de tarjeta (texto) con repositorios simulados.
- Prueba manual en el móvil (Chrome Android y Safari iOS) con la web desplegada: registro → sesión de
  voz y de texto → resumen → estadísticas; en Firefox, comprobar que arranca en modo texto.
- `flutter analyze`, `flutter test` y `flutter build web` en verde en CI.

## Lo que queda al implementador
Diseño visual concreto, textos de la UI, paleta, iconos, nombre final de la app y prompts exactos
del pipeline de contenido.
