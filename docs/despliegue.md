# Despliegue de GALDI

La app web se publica en GitHub Pages: <https://javiierruizz7.github.io/GALDI/>.
El backend es un proyecto de Supabase (plan gratuito). Estos pasos se hacen
una sola vez; después, cada push a `main` vuelve a publicar la web.

## 1. Proyecto de Supabase

1. Crea un proyecto en <https://supabase.com/dashboard> (región de la UE).
2. Enlázalo, sube el esquema y carga el vocabulario:

   ```bash
   npx supabase login
   npx supabase link --project-ref <ref-del-proyecto>
   npx supabase db push --remote
   npx supabase db query --remote -f supabase/content/en_es.sql
   ```

   Sin `--remote`, la CLI trabaja sobre la base local.

   No uses `--include-seed`: `supabase/seed.sql` es solo una muestra para
   desarrollo y tests. La última orden se puede repetir siempre que cambie el
   vocabulario: corrige y añade palabras sin borrar ninguna ni tocar el
   progreso de nadie.

3. En **Authentication → Sign In / Providers**: desactiva *Allow new users to
   sign up* (solo se entra por invitación) y deja activo *Email*.
4. En **Authentication → URL Configuration**:
   - *Site URL*: `https://javiierruizz7.github.io/GALDI/`
   - *Redirect URLs*: añade `https://javiierruizz7.github.io/GALDI/`
     (y `http://localhost:*` si quieres probar enlaces en local).
5. En **Project Settings → API Keys** copia la *Project URL* y la
   *Publishable key* (empieza por `sb_publishable_`). **No** uses la
   *secret key* en la app.

## 2. Secretos del repositorio

En GitHub → **Settings → Secrets and variables → Actions** crea:

| Secreto | Valor |
|---|---|
| `SUPABASE_URL` | la *Project URL* |
| `SUPABASE_PUBLISHABLE_KEY` | la *Publishable key* |

La clave publicable acaba dentro de la web (es pública por diseño; la
seguridad la dan las políticas RLS de la base de datos).

## 3. GitHub Pages

En **Settings → Pages → Build and deployment** elige *Source: GitHub
Actions*. El flujo `Despliegue` publica en cada push a `main` (o a mano
desde la pestaña *Actions*).

El flujo `Keep-alive de Supabase` hace una consulta cada 3 días para que el
proyecto gratuito no se pause. Puedes lanzarlo a mano para comprobar que
los secretos están bien.

## 4. Invitar a alguien

En Supabase → **Authentication → Users → Invite user**, escribe su correo.
Le llegará un enlace; al abrirlo, la app le pide crear la contraseña y
después hace la primera vez (nick, vehículo, micrófono y tutorial).

## 5. Cambios en la base de datos

Las migraciones nuevas de `supabase/migrations/` se aplican con:

```bash
npx supabase db push --remote
```

Nunca edites una migración ya aplicada: crea una nueva.
