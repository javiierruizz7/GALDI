import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/progress/domain/section_progress.dart';

import '../../helpers/fakes.dart';

void main() {
  test('fromRow lee las columnas de get_sections', () {
    final s = SectionProgress.fromRow(const {
      'cefr': 'B1',
      'kind': 'topic',
      'value': 'food',
      'label': 'Comida',
      'total': 9,
      'seen': 5,
      'learned': 4,
      'mastered': 2,
      'due': 1,
    });
    expect(
      (s.cefr, s.kind, s.value, s.label),
      ('B1', FilterKind.topic, 'food', 'Comida'),
    );
    expect((s.total, s.seen, s.learned, s.mastered, s.due), (9, 5, 4, 2, 1));
  });

  test('totales: solo cuentan las filas de nivel', () {
    final s = Sections([
      level('A1', learned: 5, mastered: 2, due: 3),
      section('food', learned: 5, mastered: 2, due: 3),
      level('A2', learned: 1, due: 1),
    ]);
    expect((s.learned, s.mastered, s.due), (6, 2, 4));
  });

  test('nivel actual: el primero con palabras sin ver desde el de partida', () {
    final s = Sections([level('A1'), level('A2', seen: 20), level('B1')]);
    expect(s.currentLevel('A1'), 'A1');
    expect(s.currentLevel('A2'), 'B1');
    expect(Sections([level('A1', seen: 20)]).currentLevel('A1'), 'A1');
    expect(const Sections([]).currentLevel('B2'), 'B2');
  });
}
