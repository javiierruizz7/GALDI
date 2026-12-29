#!/usr/bin/env bash
# Tests de la base de datos en un Supabase temporal, con otro nombre y otros
# puertos (5532x): no toca la base local ni depende de su contenido.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
clean() {
  npx supabase stop --no-backup --workdir "$work" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap clean EXIT
cp -r supabase "$work/"
rm -rf "$work/supabase/.temp" "$work/supabase/.branches"
sed -i 's/"GALDI"/"GALDItest"/; s/\b5432\([0-9]\)\b/5532\1/g; s/\b8083\b/18083/g' \
  "$work/supabase/config.jsonc"
grep -q '"GALDItest"' "$work/supabase/config.jsonc" # si no, no seguir
npx supabase start --workdir "$work" \
  -x studio,imgproxy,edge-runtime,logflare,vector,realtime,storage-api,mailpit \
  >/dev/null
npx supabase test db --workdir "$work"
