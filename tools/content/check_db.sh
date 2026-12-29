#!/usr/bin/env bash
# Carga el vocabulario dos veces en la base local, comprueba el resultado y lo
# deshace todo: no cambia nada. Requiere `npx supabase start`.
set -euo pipefail
cd "$(dirname "$0")/../.."
content=supabase/content/en_es.sql
expected=$(grep -c '^{"key"' "$content")

{
  echo "begin;"
  echo "create temp table before as select count(*) n from public.card_states;"
  cat "$content" "$content"
  cat <<SQL
do \$\$
declare n int;
begin
  select count(*) into n from public.concepts where key is not null;
  assert n = $expected, format('se esperaban $expected palabras con clave y hay %s', n);
  select count(*) into n from public.concepts c where key is null
    and exists (select 1 from public.concept_lang_meta m where m.concept_id = c.id and m.lang = 'en');
  assert n = 0, format('%s palabras de muestra sin adoptar', n);
  select count(*) into n from public.concepts c where key is not null
    and (select count(*) from public.lesson_concepts lc where lc.concept_id = c.id) <> 1;
  assert n = 0, format('%s palabras sin isla o en varias', n);
  select count(*) into n from public.lessons l
    where not exists (select 1 from public.lesson_concepts lc where lc.lesson_id = l.id);
  assert n = 0, format('%s islas vacías', n);
  assert (select count(*) from public.card_states) = (select b.n from before b), 'se ha perdido progreso';
end \$\$;
select 'palabras: ' || count(*) from public.concepts where key is not null;
select 'islas: ' || string_agg(cefr || ' ' || n, ', ' order by cefr)
  from (select cefr, count(*) n from public.lessons where lang = 'en' group by cefr) x;
rollback;
SQL
} | docker exec -i supabase_db_GALDI psql -U postgres -v ON_ERROR_STOP=1 -qAt
echo "Carga correcta (deshecha)."
