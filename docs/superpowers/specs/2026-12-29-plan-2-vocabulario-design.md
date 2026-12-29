# Diseño: Plan 2 — vocabulario real

Desarrolla el apartado «Contenido» de `2026-12-09-app-idiomas-design.md`. El autor delegó las decisiones
(«sigue sin preguntarme nada», 2026-12-29); todas las de aquí son del implementador y se pueden corregir.

## Decisiones

- **Fuente de verdad:** ficheros de texto en `tools/content/words/`, uno por nivel o colección, revisables a mano
  y en git. La base de datos se genera a partir de ellos.
- **El «paso de IA»** (traducción, pistas, sinónimos, tema y ejemplos) lo escribe Claude Code en esos ficheros, sin
  API ni clave. No hay llamadas a servicios al generar.
- **Licencias:**
  - *CEFR-J Wordlist 1.5* (A1–B2): uso libre, también comercial, citándola. Guía la selección y el nivel.
  - *CMUdict*: tipo BSD, con aviso de copyright. De él sale la fonética.
  - *Octanove C1/C2* es CC BY-SA: **no se usa**, para no obligar a publicar el vocabulario con esa licencia.
  - *Tatoeba* no hace falta: los ejemplos son propios.
  - La app gana una pantalla de créditos.
- **Clave estable** (`concepts.key`, p. ej. `mother.noun`): volver a cargar corrige las palabras sin duplicarlas ni
  perder el progreso. La primera carga adopta las palabras de muestra que coincidan.
- **Nunca se borra** una palabra al cargar: borrarla se llevaría el progreso de la gente.
- **Las islas no se reordenan:** las palabras nuevas van a islas nuevas (`generate_lessons`).
- **`supabase/seed.sql` no cambia:** sigue siendo la muestra pequeña de desarrollo y tests.
- **Idioms:** tema propio («Idioms») y tipo `phrase`. La tarjeta muestra la expresión equivalente en español y,
  como pista, su significado cuando no se deduce.

## Reglas que comprueba el generador

- Nivel, tema y tipo conocidos; sustantivos en español con artículo.
- Clave única.
- Dos palabras con el mismo texto en español llevan pista las dos, y pistas distintas.
- La pista no contiene la respuesta.
- Inglés sin artículo ni «to» inicial (el corrector los quita de lo que escribe el usuario).
- Ejemplo en los dos idiomas o en ninguno.
- Toda palabra suelta tiene fonética.

## Entregas

1. Generador, carga y créditos, con **A1, A2 e idioms**.
2. **B1** (2026-12-29), con el mismo formato.
3. **B2 y C1** (2026-12-29), más idioms en A2–C1 y conjunciones en los cinco niveles. C1 es selección propia:
   la CEFR-J no llega a C1.
4. **Ejemplos y registro** (2026-12-29): frase de ejemplo en todos los verbos, adjetivos, adverbios, preposiciones y
   conjunciones de B2 y C1, y en sus idioms salvo los refranes, que ya son frases. Los sustantivos quedan en su mayoría
   sin ejemplo. Las conjunciones indican su registro: formal, informal o indiferente (`lexemes.register`).
5. **Más ejemplos** (2026-12-29): 1500 frases nuevas. A1 y A2 quedan completos; en B1, lo gramatical, los idioms, los
   adverbios y parte de los verbos. En total, 4782 de 7946 palabras tienen ejemplo.
