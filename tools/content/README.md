# Vocabulario

`words/*.txt` es la fuente de verdad. De ahí sale `supabase/content/en_es.sql`, que no se edita a mano.

## Formato

```text
[home A1 noun]
el banco (para sentarse) = bench : Hay un banco en el parque. / There is a bench in the park.
el piso (vivienda) = apartment, flat
la orilla (del río) = bank, riverbank #river
```

- Cabecera: `[tema nivel tipo]`. Los temas están en `TOPICS` (`build.py`). `noun*` admite sustantivos sin artículo.
- Línea: `español (pista) = respuesta, otras aceptadas #sufijo : ejemplo / example`. Solo son obligatorios el español
  y la respuesta. Si alguna respuesta lleva comas, se separan con `;`.
- Verbos en infinitivo, sin «to»; sustantivos en inglés sin artículo; inglés americano, con el británico como alternativa.
- En las conjunciones, `[formal]` o `[informal]` detrás de una respuesta indica su registro: `until, till [informal]`.
  Sin marca, vale para ambos («indiferente»).
- La pista es obligatoria si el mismo texto en español aparece dos veces.
- La **clave** de cada palabra es `respuesta.tipo` más el `#sufijo`, que solo hace falta si se repite. Cambiar la
  respuesta principal, el tipo o el sufijo cambia la clave: la palabra se cargaría como nueva y la antigua se quedaría.
  Lo demás se corrige sin problema. El orden de las líneas es el orden de aparición.

## Cambiar o añadir palabras

1. Edita `words/*.txt`.
2. `python3 tools/content/build.py`. Avisa de los errores. Si falta la fonética, añade `--cmudict RUTA` con un
   [cmudict.dict](https://github.com/cmusphinx/cmudict) completo o escríbela en `ipa_overrides.txt`.
3. `tools/content/check_db.sh`: prueba la carga en la base local y la deshace.
4. Carga: `npx supabase db query -f supabase/content/en_es.sql` (con `--remote`, en producción).

Con el vocabulario cargado en local, `npx supabase test db` falla, porque los tests cuentan con la muestra.
`npx supabase db reset` vuelve a ella, pero **borra los usuarios y el progreso locales**.

## Fuentes

Niveles orientados por la CEFR-J Wordlist 1.5 (con excepciones: objetos cotidianos que allí son B1 están en A2).
La lista acaba en B2: el nivel C1 es selección propia.
Fonética de CMUdict (`cmudict.txt` es un extracto). Traducciones, pistas y ejemplos escritos con IA.
