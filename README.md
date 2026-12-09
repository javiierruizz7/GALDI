# GALDI

App web (pensada para el móvil) para aprender idiomas con tarjetas y repetición espaciada.
Primera versión: inglés A1–C1 desde español. Hecha con Flutter y Supabase.

- Diseño: [`docs/superpowers/specs/2026-12-09-app-idiomas-design.md`](docs/superpowers/specs/2026-12-09-app-idiomas-design.md)
- Planes: [`docs/superpowers/plans/`](docs/superpowers/plans/)

## Requisitos

- Flutter 3.47 (canal stable)
- Docker (para la base de datos local de Supabase)
- Node.js 22 (para la CLI de Supabase: `npm install`)

## Comandos

```bash
npm install                 # instala la CLI de Supabase
flutter pub get

flutter analyze             # linter
flutter test                # tests de la app
flutter build web           # build

npx supabase start          # base de datos local (Docker)
npx supabase test db        # tests pgTAP de la base de datos
npx supabase stop
```

El acceso es solo por invitación: el registro libre está desactivado (`enable_signup: false`).
