import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/session/domain/session_card.dart';

void main() {
  test('filtro vacío = General', () {
    expect(const PracticeFilter().isEmpty, isTrue);
    expect(const PracticeFilter(topics: {'home'}).isEmpty, isFalse);
  });

  test('igualdad por contenido y copia con cambios', () {
    const a = PracticeFilter(levels: {'A1'}, topics: {'home'});
    expect(a, const PracticeFilter(topics: {'home'}, levels: {'A1'}));
    expect(a.toggle(FilterKind.topic, 'food').topics, {'home', 'food'});
    expect(a.toggle(FilterKind.level, 'A1').levels, isEmpty);
    expect(a.toggle(FilterKind.pos, 'verb').pos, {'verb'});
  });

  test('la petición de práctica es de tipo practice', () {
    const r = PracticeRequest(
      count: 20,
      mode: AnswerMode.text,
      filter: PracticeFilter(),
    );
    expect(r.kind, 'practice');
  });
}
