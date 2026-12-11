/// Logros (sellos del pasaporte). Los códigos son los de la BD.
library;

import 'package:flutter/material.dart';

class Achievement {
  const new(this.code, this.title, this.description, this.icon);

  final String code;
  final String title;
  final String description;
  final IconData icon;
}

const achievements = <Achievement>[
  Achievement(
    'streak_3',
    'Tres días navegando',
    'Racha de 3 días',
    Icons.local_fire_department,
  ),
  Achievement(
    'streak_7',
    'Una semana a bordo',
    'Racha de 7 días',
    Icons.local_fire_department,
  ),
  Achievement(
    'streak_30',
    'Un mes de travesía',
    'Racha de 30 días',
    Icons.local_fire_department,
  ),
  Achievement(
    'streak_100',
    'Lobo de mar',
    'Racha de 100 días',
    Icons.local_fire_department,
  ),
  Achievement(
    'learned_50',
    'Primeras 50',
    '50 palabras aprendidas',
    Icons.menu_book,
  ),
  Achievement(
    'learned_250',
    'Diccionario de bolsillo',
    '250 palabras aprendidas',
    Icons.menu_book,
  ),
  Achievement(
    'learned_1000',
    'Mil palabras',
    '1.000 palabras aprendidas',
    Icons.menu_book,
  ),
  Achievement(
    'sea_A1',
    'Mar A1 completo',
    'Todas las palabras de A1',
    Icons.waves,
  ),
  Achievement(
    'sea_A2',
    'Mar A2 completo',
    'Todas las palabras de A2',
    Icons.waves,
  ),
  Achievement(
    'sea_B1',
    'Mar B1 completo',
    'Todas las palabras de B1',
    Icons.waves,
  ),
  Achievement(
    'sea_B2',
    'Mar B2 completo',
    'Todas las palabras de B2',
    Icons.waves,
  ),
  Achievement(
    'sea_C1',
    'Mar C1 completo',
    'Todas las palabras de C1',
    Icons.waves,
  ),
  Achievement(
    'combo_10',
    'Racha de aciertos',
    'Combo de 10 en una sesión',
    Icons.bolt,
  ),
  Achievement('combo_25', 'Imparable', 'Combo de 25 en una sesión', Icons.bolt),
  Achievement(
    'first_voice',
    'Primera palabra en voz alta',
    'Termina una sesión respondiendo por voz',
    Icons.mic,
  ),
  Achievement(
    'ranking_winner',
    'Capitán de la semana',
    'Gana el ranking de una semana',
    Icons.emoji_events,
  ),
  Achievement(
    'first_city',
    'Primera ciudad',
    'Una isla con todas sus palabras dominadas',
    Icons.location_city,
  ),
  Achievement(
    'archipelago_done',
    'Archipiélago completo',
    'Todas las islas de un archipiélago en ciudad',
    Icons.public,
  ),
];

Achievement? achievementByCode(String code) =>
    achievements.where((a) => a.code == code).firstOrNull;
