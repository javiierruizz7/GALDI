# Plan 2 (vocabulario real), entrega 1

**Goal:** Sustituir la muestra por vocabulario A1–A2 real e idioms, con un proceso repetible para ampliarlo.

**Spec:** `docs/superpowers/specs/2026-12-29-plan-2-vocabulario-design.md`

## Review Focus

1. Cargar dos veces no duplica nada.
2. Cargar sobre una base con progreso no lo pierde.
3. Corregir una traducción actualiza la palabra existente.
4. Palabras ambiguas («el banco») con pista distinta.
5. Cargar con y sin las palabras de muestra.

## Tareas

- [x] **1. Generador** `tools/content/build.py` (solo biblioteca estándar), con tests `unittest`:
  lee `words/*.txt`, valida, calcula la fonética y escribe `supabase/content/en_es.sql`.
- [x] **2. BD:** migración con `concepts.key` e `import_content(jsonb)`; test pgTAP `15_import_content.test.sql`.
- [x] **3. Contenido** A1, A2 e idioms, y revisión.
- [x] **4. Créditos** en Perfil; CI que genera, carga dos veces y comprueba; `docs/despliegue.md`.
- [x] **5. Verificación** completa. En Chrome no se probó: cargarlo en local rompe los tests con la muestra.
