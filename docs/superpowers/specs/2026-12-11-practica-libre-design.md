# Diseño: pestaña «Practicar» (práctica libre y diccionario)

## Qué pide el autor

Una zona para practicar eligiendo tú los temas (Casa, idioms…), el nivel y lo que quieras filtrar, con
acceso a **todo** el vocabulario sin pasar por las islas, y un modo «General» con absolutamente todo.

## Decisiones del autor (2026-12-11)

- **Ubicación:** pestaña nueva «Practicar» en 2.º lugar. Barra: Mapa · Practicar · Progreso · Ranking · Perfil.
  «Logros» (el pasaporte) pasa a abrirse desde Perfil.
- **Progreso:** cuenta todo. Actualiza FSRS y da XP, combo, racha y logros. Las palabras nuevas acertadas
  cuentan como aprendidas, también en sus islas.
- **Orden:** mezcla inteligente. Primero las que tocan y las más falladas, luego nuevas y luego ya vistas; todo
  barajado.
- **Diccionario:** sí. Lista con buscador y los mismos filtros. Al tocar una palabra se ven la traducción, la IPA
  y el ejemplo, y se puede escuchar.

## Decisiones mías (corregibles)

- **Pantalla:** «Practicar» tiene dos vistas, `Practicar` y `Diccionario`, que comparten los filtros.
- **Filtros:** salen de los datos (RPC `practice_filters`). Solo se ofrecen los temas, niveles y tipos que tienen
  palabras, con su número; cuando el Plan 2 añada idioms o temas nuevos, aparecerán solos. El tipo `phrase` se
  muestra como «Expresiones e idioms».
- **«General»:** una tarjeta destacada arriba, «Todo el vocabulario · N palabras», que practica sin filtros. Con
  filtros, el botón dice «Practicar N» y debajo «M palabras con estos filtros».
- **Nº de tarjetas** (10/20/30/50) y **modo** (voz/texto): los mismos que en «Personalizar» y guardados igual.
- **Mezcla** (RPC `build_practice`) para N tarjetas:
  - hasta un 30 % de vencidas;
  - hasta un 20 % de las más falladas;
  - hasta un 30 % de nuevas al azar;
  - el resto, cualquier palabra del filtro al azar (vistas o nuevas);
  - el orden final se baraja.

  Tipos de tarjeta: `due`, `leech`, `new` y `seen`; solo `new` suma el +5 de palabra nueva.
- **Tipo de sesión** en la BD: `practice`.
- **Buscador:** ignora mayúsculas y tildes, y busca en español y en inglés. Muestra 30 resultados por página con
  «Cargar más». Cada palabra lleva su estado: nueva, aprendiendo, aprendida o dominada.
- **«Personalizar»** del mapa se queda como está (es el repaso del día).
