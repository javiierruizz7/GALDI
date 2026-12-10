/// El mapa: mares (niveles) -> archipiélagos (temas) -> islas (lecciones).
library;

import 'package:galdi/features/map/domain/island.dart';

class Archipelago {
  const new({
    required this.topicSlug,
    required this.topicName,
    required this.topicIcon,
    required this.islands,
  });

  final String topicSlug;
  final String topicName;
  final String topicIcon;
  final List<Island> islands;
}

class Sea {
  const new({required this.cefr, required this.archipelagos});

  final String cefr;
  final List<Archipelago> archipelagos;

  Iterable<Island> get islands => archipelagos.expand((a) => a.islands);
  int get total => islands.fold(0, (s, i) => s + i.total);
  int get learned => islands.fold(0, (s, i) => s + i.learned);
  int get islandCount => islands.length;
}

class WorldMap {
  const new(this.seas);

  /// Agrupa las islas en el orden en que llegan (el de `get_map`).
  factory fromIslands(List<Island> islands) {
    final seas = <Sea>[];
    for (final island in islands) {
      if (seas.isEmpty || seas.last.cefr != island.cefr) {
        seas.add(Sea(cefr: island.cefr, archipelagos: []));
      }
      final archipelagos = seas.last.archipelagos;
      if (archipelagos.isEmpty ||
          archipelagos.last.topicSlug != island.topicSlug) {
        archipelagos.add(
          Archipelago(
            topicSlug: island.topicSlug,
            topicName: island.topicName,
            topicIcon: island.topicIcon,
            islands: [],
          ),
        );
      }
      archipelagos.last.islands.add(island);
    }
    return WorldMap(seas);
  }

  final List<Sea> seas;

  Iterable<Island> get islands => seas.expand((s) => s.islands);
  bool get isEmpty => seas.isEmpty;
  Island? get next => islands.where((i) => i.isNext).firstOrNull;
  Island? get lastPracticed =>
      islands.where((i) => i.isLastPracticed).firstOrNull;
}
