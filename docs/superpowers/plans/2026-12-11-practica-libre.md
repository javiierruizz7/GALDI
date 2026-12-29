# Pestaña «Practicar» Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Pestaña «Practicar» para practicar cualquier parte del vocabulario (o todo, «General») con filtros de
tema, nivel y tipo, más un diccionario con buscador.

**Architecture:** Tres RPC nuevas (`practice_filters`, `build_practice`, `search_vocabulary`). `build_practice`
devuelve tarjetas con la misma forma que `build_session` (reutiliza `render_session_cards`), así que la sesión,
el diario y la capa de juego no cambian. En el cliente, `features/practice/` (filtros, repositorio y pantalla) y un
`PracticeRequest` nuevo para `SessionScreen`.

**Tech Stack:** el de los planes 3a/3b.

**Spec:** `docs/superpowers/specs/2026-12-11-practica-libre-design.md`

## Global Constraints

- Las del 3a/3b (paleta, 80 columnas, `new(...)`, migraciones nuevas, `search_path=''`, TDD).
- La sesión de práctica cuenta como cualquier otra: graba repasos, da XP y logros. Tipo `practice`.
- Barra: Mapa · Practicar · Progreso · Ranking · Perfil. El pasaporte se abre desde Perfil (`/passport`).

## Review Focus

1. **Filtro sin palabras** → mensaje «No hay palabras con estos filtros» y el botón desactivado, sin sesión vacía
   (Task 3).
2. **Búsqueda sin tildes** («cafe» encuentra «café») y en ambos idiomas (Task 1).
3. **«General» con menos palabras que N** → sesión con todas las que haya, sin error (Task 1).
4. **Nada repetido** en una sesión, aunque una palabra esté en varios temas (Task 1).
5. **Usuario B** no ve el estado de las palabras de A en el diccionario (Task 1).

---

### Task 1: BD — filtros, sesión de práctica y diccionario
- Migración `20261213000001_practice.sql` y test `14_practice.test.sql`.
- `practice_sessions.kind` admite `practice`.
- `practice_filters(p_source, p_target) → table(kind text, value text, label text, words int)`: `kind` es
  `level`, `topic` o `pos`, y `words` cuántas palabras hay.
- `build_practice(p_source, p_target, p_count, p_levels, p_topics, p_pos)`: misma forma que `build_session`, con la
  mezcla del diseño, sin repetir y barajada.
- `search_vocabulary(p_source, p_target, p_query, p_levels, p_topics, p_pos, p_limit, p_offset)
  → table(concept_id, prompt, answer, cefr, pos, ipa, example_source, example_target, status, total)`. `status` es
  `new`, `learning`, `learned` o `mastered`.
- Tests:
  - tipos de tarjeta y sin repetidos;
  - filtro por tema y por nivel;
  - pocas palabras;
  - búsqueda sin tildes y en inglés;
  - estado propio y que B no vea el de A;
  - `start_session(..., 'practice')`.
- Commit `feat(db): práctica libre y diccionario`.

### Task 2: Dominio y datos
- `PracticeFilter{levels, topics, pos}`, `PracticeRequest(count, mode, filter)` con `kind` `practice`.
- `PracticeRepository{filters(), search(query, filter, offset)}` con su versión Supabase.
- `SessionRepository.buildPractice(PracticeRequest)` y `SessionScreen` que la usa.
- Dobles de prueba en `fakes.dart`.
- Tests:
  - `SessionScreen` con `PracticeRequest` llama a `buildPractice` y empieza la sesión `practice`;
  - igualdad de filtros.
- Commit `feat(practice): petición y repositorio de práctica`.

### Task 3: Pantalla «Practicar»
- Tarjeta «General» con el total; chips de Temas, Nivel y Tipo con su número; recuento con los filtros; nº de
  tarjetas y modo; botón «Practicar N» que abre `/session` con `PracticeRequest`.
- Tests:
  - «General» lanza la sesión sin filtros;
  - elegir un tema la lanza con él;
  - un filtro sin palabras desactiva el botón y muestra el mensaje;
  - el tipo `phrase` aparece como «Expresiones e idioms».
- Commit `feat(practice): pantalla de práctica libre`.

### Task 4: Diccionario
- Vista «Diccionario» en la misma pantalla: buscador con espera de 300 ms, mismos filtros, lista con nivel y
  estado, y «Cargar más».
- Al tocar una palabra se abre una ficha con traducción, IPA, ejemplo y «Escuchar».
- Tests:
  - la búsqueda llama al repositorio con el texto;
  - la lista pinta el estado;
  - la ficha pronuncia la palabra;
  - «Cargar más» pide el siguiente bloque.
- Commit `feat(practice): diccionario con buscador`.

### Task 5: Navegación
- Rama `/practice` en 2.º lugar; `/passport` sale de la barra y pasa a ser una ruta propia; en Perfil, «Pasaporte
  de logros».
- Tests:
  - barra `[Mapa, Practicar, Progreso, Ranking, Perfil]`;
  - Perfil abre `/passport`.
- Prueba manual en Chrome contra la BD local.
- Commit `feat(practice): pestaña Practicar y pasaporte en Perfil`.
