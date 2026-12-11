import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/map/domain/island.dart';
import 'package:galdi/features/map/domain/island_phase.dart';
import 'package:galdi/features/map/domain/world_map.dart';

Map<String, dynamic> row({
  required int id,
  required String cefr,
  required String topic,
  int ord = 1,
  int total = 20,
  int seen = 0,
  int learned = 0,
  int mastered = 0,
  int due = 0,
  bool next = false,
  bool last = false,
}) => {
  'lesson_id': id,
  'cefr': cefr,
  'topic_slug': topic,
  'topic_name': topic.toUpperCase(),
  'topic_icon': topic,
  'topic_order': 1,
  'lesson_ord': ord,
  'total': total,
  'seen': seen,
  'learned': learned,
  'mastered': mastered,
  'due': due,
  'is_next': next,
  'is_last_practiced': last,
};

void main() {
  group('islandPhaseFor', () {
    IslandPhase phase(int seen, int learned, int mastered, {int total = 20}) =>
        islandPhaseFor(
          total: total,
          seen: seen,
          learned: learned,
          mastered: mastered,
        );

    test('lección sin terminar -> hoguera', () {
      expect(phase(0, 0, 0), IslandPhase.campfire);
      expect(phase(19, 19, 0), IslandPhase.campfire);
    });
    test('lección hecha -> cabañas', () {
      expect(phase(20, 9, 0), IslandPhase.huts);
    });
    test('50 % aprendidas -> casas', () {
      expect(phase(20, 10, 0), IslandPhase.houses);
    });
    test('75 % aprendidas -> edificios', () {
      expect(phase(20, 15, 0), IslandPhase.buildings);
      expect(phase(20, 20, 19), IslandPhase.buildings);
    });
    test('todas dominadas -> ciudad', () {
      expect(phase(20, 20, 20), IslandPhase.city);
    });
    test('isla vacía -> hoguera', () {
      expect(phase(0, 0, 0, total: 0), IslandPhase.campfire);
    });
  });

  group('Island', () {
    test('fromRow lee las columnas de get_map', () {
      final i = Island.fromRow(
        row(
          id: 7,
          cefr: 'A2',
          topic: 'food',
          ord: 3,
          seen: 20,
          learned: 20,
          mastered: 20,
          due: 2,
          next: true,
        ),
      );
      expect(i.lessonId, 7);
      expect(i.cefr, 'A2');
      expect(i.topicSlug, 'food');
      expect(i.topicName, 'FOOD');
      expect(i.lessonOrd, 3);
      expect(i.due, 2);
      expect(i.isNext, isTrue);
      expect(i.isLastPracticed, isFalse);
      expect(i.phase, IslandPhase.city);
      expect(i.isComplete, isTrue);
    });
  });

  group('WorldMap', () {
    final map = WorldMap.fromIslands([
      Island.fromRow(
        row(id: 1, cefr: 'A1', topic: 'family', seen: 20, learned: 5),
      ),
      Island.fromRow(
        row(id: 2, cefr: 'A1', topic: 'family', ord: 2, last: true),
      ),
      Island.fromRow(row(id: 3, cefr: 'A1', topic: 'food', next: true)),
      Island.fromRow(
        row(id: 4, cefr: 'A2', topic: 'food', total: 10, learned: 4),
      ),
    ]);

    test('agrupa en mares y archipiélagos respetando el orden', () {
      expect(map.seas.map((s) => s.cefr), ['A1', 'A2']);
      expect(map.seas[0].archipelagos.map((a) => a.topicSlug), [
        'family',
        'food',
      ]);
      expect(map.seas[0].archipelagos[0].islands.map((i) => i.lessonId), [
        1,
        2,
      ]);
      expect(map.seas[1].archipelagos.single.islands.single.lessonId, 4);
    });

    test('contadores por mar', () {
      expect(map.seas[0].total, 60);
      expect(map.seas[0].learned, 5);
      expect(map.seas[0].islandCount, 3);
      expect(map.seas[1].total, 10);
    });

    test('siguiente destino y última practicada', () {
      expect(map.next?.lessonId, 3);
      expect(map.lastPracticed?.lessonId, 2);
    });

    test('mapa vacío', () {
      final empty = WorldMap.fromIslands(const []);
      expect(empty.seas, isEmpty);
      expect(empty.next, isNull);
      expect(empty.isEmpty, isTrue);
    });
  });
}
