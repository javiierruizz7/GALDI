/// Color de cada nivel.
library;

import 'package:flutter/painting.dart';

/// Niveles que ofrece la app, en orden.
const cefrLevels = ['A1', 'A2', 'B1', 'B2', 'C1'];

/// Color con el que se pinta un nivel (con texto blanco encima).
Color levelColor(String cefr) => switch (cefr) {
  'A1' => const Color(0xFF1B7F73),
  'A2' => const Color(0xFF125A8C),
  'B1' => const Color(0xFF3D7A35),
  'B2' => const Color(0xFF6A4C9C),
  _ => const Color(0xFFA8431B),
};
