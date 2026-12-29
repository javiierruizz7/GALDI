# Tarjetas por secciones y pestaña «Estructuras»

Petición del autor: quitar las islas, elegir las tarjetas por secciones de tema y nivel, y añadir una sección
informativa que explique estructuras, con ejemplos y dividida por nivel. Sustituye al mapa del Plan 3.

## Tarjetas (portada, `/practice`)

- **Secciones:** «Repaso del día» y, para cada nivel (o «Todos»), una sección por tema y otra por tipo de palabra, con
  su progreso y lo pendiente. Se abre en el nivel del usuario: el primero, desde el de partida, con palabras sin ver.
- **A medida** (filtros combinados y «General») y **Diccionario** siguen como estaban.
- Repaso del día: primero lo vencido, luego lo fallado y después palabras nuevas desde el nivel de partida.

## Estructuras (`/structures`)

- Solo consulta: ni puntúa ni guarda nada. Contenido en `assets/structures/{a1,a2,b1,b2,c1}.txt` (formato en
  `lib/features/structures/domain/structure.dart`); cada estructura lleva fórmula, explicación, al menos dos
  ejemplos con audio y, a veces, un error habitual.

## Base de datos

- `get_sections` da las secciones con su progreso. Las lecciones («islas») siguen en la base, pero la app ya no usa
  `get_map` ni `build_lesson_session`.
- Logros: `first_city` es ahora «Domina 20 palabras» y `archipelago_done`, «Sección completa». Los códigos no cambian.
