/// Niveles de jugador: XP total para alcanzar el nivel n =
/// round(100 · (n − 1)^1.73).
library;

import 'dart:math' as math;

const maxLevel = 99;

int xpForLevel(int level) =>
    level <= 1 ? 0 : (100 * math.pow(level - 1, 1.73)).round();

int levelForXp(int xp) {
  var level = 1;
  while (level < maxLevel && xp >= xpForLevel(level + 1)) {
    level++;
  }
  return level;
}

/// Nivel, XP dentro del nivel y XP que hace falta para pasar al siguiente
/// (0 en el nivel máximo).
({int level, int into, int needed}) levelProgress(int xp) {
  final level = levelForXp(xp);
  final start = xpForLevel(level);
  final needed = level == maxLevel ? 0 : xpForLevel(level + 1) - start;
  return (level: level, into: xp - start, needed: needed);
}
