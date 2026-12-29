# GALDI — normas de trabajo

App Flutter web (móvil primero; Android/iOS en el futuro) para aprender idiomas, con backend Supabase.
Diseño: `docs/superpowers/specs/2026-12-09-app-idiomas-design.md` · Planes: `docs/superpowers/plans/`.

## Comandos

- Tests app: `flutter test`
- Tests base de datos: `npx supabase test db` (requiere `npx supabase start`, con Docker). Cuentan con las 132
  palabras de muestra: si la base local tiene el vocabulario completo, usa `tools/test_db.sh` (base temporal aparte)
- Vocabulario (`tools/content/README.md`): `python3 -m unittest discover tools/content`,
  `python3 tools/content/build.py` (regenera el SQL) y `tools/content/check_db.sh`
- Linter: `flutter analyze`
- Build: `flutter build web --dart-define-from-file=config/local.example.json`
- Ejecutar en local: `npx supabase start`, copiar `config/local.example.json` a
  `config/local.json` con la `PUBLISHABLE_KEY` de `npx supabase status` y
  `flutter run -d chrome --dart-define-from-file=config/local.json`
- Despliegue: `docs/despliegue.md`

## Verificación (OBLIGATORIO)

- Nunca declares una tarea como terminada sin pruebas de que funciona.
  Antes de decir "hecho", ejecuta y muestra la salida de:
  - los tests (`flutter test` y, si se toca `supabase/`, `npx supabase test db`)
  - el linter (`flutter analyze`)
  - la compilación/build (`flutter build web`)
- Si algo falla, arréglalo o informa del fallo explícitamente. No lo ocultes
  ni lo des por bueno.
- Para funcionalidad nueva o bugs, sigue TDD:
  1. Escribe primero los tests que describen el comportamiento esperado.
  2. Ejecútalos y confirma que fallan.
  3. Implementa hasta que pasen. No modifiques los tests para que pasen
     salvo que se pida.
- No desactives, borres ni marques como `skip` tests existentes sin permiso.
- Al terminar, resume: qué ficheros han cambiado, qué comportamiento cambia,
  cómo se ha verificado y cualquier limitación conocida.
- Si no sabes cómo verificar algo, pregunta antes de continuar.

## Git (OBLIGATORIO)

- Antes de empezar, comprueba con `git status` que el árbol de trabajo está
  limpio. Si no lo está, avisa y no sigas.
- Nunca trabajes directamente en `main`/`master`: crea una rama
  descriptiva (`feat/...`, `fix/...`, `refactor/...`).
- Haz commits pequeños y frecuentes, uno por cambio lógico, con mensajes
  claros en formato Conventional Commits (`feat:`, `fix:`, `test:`...).
- Haz commit solo cuando los tests y el linter pasen.
- Nunca hagas `push --force`, `reset --hard`, `rebase` de ramas compartidas
  ni borres ramas sin permiso explícito.
- Nunca hagas commit de secretos (`.env`, claves, tokens). Si detectas uno,
  detente y avisa.
- No hagas `push` ni abras PRs salvo que se pida.
- El remoto usa el alias SSH `github-javiierruizz7` (cuenta `javiierruizz7`);
  no lo cambies a `github.com`. El repositorio es público: no subas datos
  personales (correo, nombre real, rutas locales).

## Agentes en paralelo (SOLO con permiso)

- Por defecto trabaja con un único agente y en secuencia.
- Solo usa subagentes o varios agentes en paralelo cuando se autorice
  expresamente. En ese caso:
  - Divide el trabajo únicamente en tareas independientes que no toquen los
    mismos ficheros.
  - Cada agente trabaja en su propio `git worktree` y su propia rama.
  - Cada agente cumple las mismas reglas de verificación y git de arriba.
  - Antes de integrar, muestra qué ha hecho cada agente y espera confirmación
    para hacer merge.
  - Si dos tareas resultan depender entre sí, para y consulta.
- Se pueden usar subagentes de solo lectura (para explorar o investigar el
  código) sin pedir permiso, siempre que no modifiquen ficheros.
