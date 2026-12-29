> **SUSTITUIDO (2026-12-10)** por `2026-12-10-plan-3-app-design.md`: el autor descartó el estilo «cebolla».
> Solo siguen vigentes de aquí las reglas de XP, niveles, logros y resumen (con los cambios que indica el nuevo diseño).

# Plan 3 (la app) — notas de diseño en curso

> **Estado (2026-12-09):** brainstorming a medias. Decidido el aspecto y la experiencia principal.
> Falta: presentar enfoques (orden de construcción y alcance), escribir el diseño completo del Plan 3,
> aprobarlo y pasar a `writing-plans`. El diseño funcional general sigue siendo
> `docs/superpowers/specs/2026-12-09-app-idiomas-design.md`.
> Bocetos de referencia: `docs/superpowers/mockups/plan-3/`. Son fragmentos del compañero visual del
> brainstorming: se pueden abrir en el navegador (los dibujos y móviles se ven; falta el marco de tarjetas).

## Decisiones del autor

- **Ambiente: tipo juego.** Elementos en la v1: **puntos (XP) y niveles**, **logros y medallas**,
  **combo de aciertos seguidos**. Sin vidas.
- **Ranking semanal** entre los usuarios invitados (se reinicia cada lunes). Todos aparecen con su
  nombre/apodo; cada uno puede **ocultarse en Ajustes**.
- **Sonidos de juego** (acierto, fallo, subir de nivel) **activados por defecto y silenciables**.
  La pronunciación de la palabra suena siempre, aparte.
- **Mascota: una cebolla morada pícara**, estilo cartoon (contorno marcado, ojos grandes asimétricos con
  una ceja levantada, sonrisa traviesa, tallos verdes largos, raíces). **Dibujo original** (ver boceto
  `cebolla-picara-v1.html`); el autor tiene una imagen de referencia generada por él con IA (no está en el
  repo). Expresiones: pícara (inicio), celebrando (acierto/combo/nivel), fallo (cejas de pena y lagrimita);
  propuesta: dormida (días sin practicar).
- **Colores:** morado cebolla (marca, botones principales) + verde tallo (aciertos, progreso); rojo rosado
  para fallos y naranja para racha/combo. **Tema claro/oscuro según el móvil**, forzable en Ajustes.
- **Inicio = «Panel de juego»** (boceto `inicio-v1.html`, opción B): cebolla pequeña saludando arriba con
  mensaje; barra de XP y nivel; tarjetas de racha, objetivo de hoy y palabras aprendidas; botón grande
  **¡PRACTICAR!** con resumen de la sesión que lanza («20 tarjetas · voz · A2–B1») y «Personalizar sesión»
  debajo; top 3 del ranking semanal; próximo logro con su progreso. Navegación inferior:
  Inicio · Ranking · Logros · Progreso · Perfil.
- **¡PRACTICAR! repite la última configuración usada** (nº de tarjetas, filtros y modo). Primera vez:
  20 tarjetas, nivel de inicio del usuario, modo voz.
- **Tarjeta** (bocetos `tarjeta-v1.html` y `tarjeta-botones-v2.html`, opción A):
  - Arriba: cerrar, barra de progreso de la sesión, combo actual (🔥 xN), «7 / 20 · 140 XP».
  - Palabra en español con nivel · tema · tipo y la pista si es ambigua («el banco (de sentarse)»).
  - Modo voz: micrófono grande con «Pulsa y habla · Te escucho en inglés»; debajo **dos botones claros del
    mismo tamaño**: «⌨️ Escribir» (morado con borde) y «🤷 No lo sé» (gris). «No lo sé» cuenta como fallo.
  - Acierto: sonido, cebolla celebrando, «+N XP» que salta, combo sube; respuesta con 🔊 y **transcripción
    fonética**, frase de ejemplo en inglés y su traducción; botón «SIGUIENTE».
  - Fallo: sonido suave, cebolla con lagrimita, combo se rompe; «Has dicho “bank”», respuesta correcta con
    audio, fonética y ejemplo; en modo voz «Me ha entendido mal (era correcto)»; «SIGUIENTE».
  - **Se pasa de tarjeta pulsando «Siguiente»** (nunca automático).
- **Transcripción fonética: sí.** Requiere un campo nuevo en el contenido (p. ej. `lexemes.ipa`) que
  generará el Plan 2.

## Propuestas mías aceptadas por el autor («me parece bien»)

- **XP por tarjeta:** acierto 10; acierto con errata o al 2º intento 5; fallo 2 (por intentarlo);
  +5 si la palabra es nueva. **Combo:** x2 desde 5 aciertos seguidos, x3 desde 10. **+20 XP** al cumplir
  el objetivo diario.
- **Niveles** con curva creciente: nivel 2 = 100 XP, nivel 5 ≈ 1.000 XP, nivel 10 ≈ 4.500 XP
  (fórmula exacta a decidir en el diseño).
- **Logros iniciales (~12):** racha de 3/7/30/100 días; 50/250/1.000 palabras aprendidas;
  completar A1/A2/B1/B2/C1; combo de 10 y de 25; primera sesión por voz; ganar una semana el ranking.
- **Resumen de sesión:** aciertos/fallos, XP ganados, mejor combo, logros conseguidos, cebolla según el
  resultado y botón «Repasar las falladas».

## Pendiente para la próxima sesión

1. Bocetos/decisiones de las pantallas que faltan: personalizar sesión, resumen de sesión, ranking, logros,
   progreso (estadísticas), perfil/ajustes, inicio de sesión / establecer contraseña (invitación).
2. Enfoques de construcción y alcance (p. ej. separar «app básica» y «capa de juego» en dos planes;
   la capa de juego necesita tablas nuevas de XP/logros y una vista de ranking que muestre datos
   de otros usuarios sin romper la RLS).
3. Nombre visible del usuario para el ranking (`profiles.display_name`) y cómo se pide en el onboarding.
4. Cómo se produce el dibujo final de la cebolla (SVG propio animable vs. imágenes generadas por el autor).
5. Escribir el diseño completo del Plan 3, revisión de constructor, aprobación y `writing-plans`.
