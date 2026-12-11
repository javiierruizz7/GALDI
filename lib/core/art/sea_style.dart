/// Paisaje de cada mar (nivel): agua, arena, suelo y decoración.
library;

import 'package:flutter/painting.dart';

/// `#RRGGBB` de un color, para escribir SVG.
String svgHex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}'
        .toUpperCase();

class SeaStyle {
  const new({
    required this.cefr,
    required this.landscape,
    required this.water,
    required this.sand,
    required this.ground,
    required this.accent,
  });

  /// A1 tropical, A2 costa, B1 bosque, B2 nieve, C1 (y C2) volcán.
  factory forCefr(String cefr) => switch (cefr) {
    'A1' => SeaStyle(
      cefr: cefr,
      landscape: 'tropical',
      water: const Color(0xFF0F4C81),
      sand: const Color(0xFFE0C98D),
      ground: const Color(0xFFFFE9A8),
      accent: const Color(0xFF1F9486),
    ),
    'A2' => SeaStyle(
      cefr: cefr,
      landscape: 'costa',
      water: const Color(0xFF125A8C),
      sand: const Color(0xFFE0C98D),
      ground: const Color(0xFFDFF0D0),
      accent: const Color(0xFF2BB3A3),
    ),
    'B1' => SeaStyle(
      cefr: cefr,
      landscape: 'bosque',
      water: const Color(0xFF0E5470),
      sand: const Color(0xFFC9B37A),
      ground: const Color(0xFFC6E3B0),
      accent: const Color(0xFF2E7D4F),
    ),
    'B2' => SeaStyle(
      cefr: cefr,
      landscape: 'nieve',
      water: const Color(0xFF2A5F8F),
      sand: const Color(0xFFC9D6E0),
      ground: const Color(0xFFF4F8FB),
      accent: const Color(0xFF7FB2D9),
    ),
    _ => SeaStyle(
      cefr: cefr,
      landscape: 'volcán',
      water: const Color(0xFF0B2E4F),
      sand: const Color(0xFF5A4640),
      ground: const Color(0xFF8C6E63),
      accent: const Color(0xFFFF8A3D),
    ),
  };

  final String cefr;
  final String landscape;
  final Color water;
  final Color sand;
  final Color ground;
  final Color accent;
}
