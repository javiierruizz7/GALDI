/// Fase de las construcciones de una isla según el progreso en sus palabras.
library;

enum IslandPhase { campfire, huts, houses, buildings, city }

/// - Lección sin terminar (alguna palabra sin ver) -> hoguera.
/// - Lección hecha -> cabañas; ≥ 50 % aprendidas -> casas;
///   ≥ 75 % aprendidas -> edificios; todas dominadas -> ciudad.
IslandPhase islandPhaseFor({
  required int total,
  required int seen,
  required int learned,
  required int mastered,
}) {
  if (total > 0 && mastered == total) return IslandPhase.city;
  if (total == 0 || seen < total) return IslandPhase.campfire;
  if (learned * 4 >= total * 3) return IslandPhase.buildings;
  if (learned * 2 >= total) return IslandPhase.houses;
  return IslandPhase.huts;
}
