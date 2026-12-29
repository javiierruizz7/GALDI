import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/flashcards/domain/answer_matcher.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';

// Solo se califica el primer intento (Plan 3a): el reintento dentro de la
// sesión no llega a FSRS.
void main() {
  group('gradeAnswer', () {
    test('texto exacto -> good', () {
      expect(gradeAnswer(match: MatchKind.exact), ReviewRating.good);
    });

    test('texto con errata -> hard', () {
      expect(gradeAnswer(match: MatchKind.typo), ReviewRating.hard);
    });

    test('fallo -> again', () {
      expect(gradeAnswer(match: MatchKind.none), ReviewRating.again);
    });

    test('"Me ha entendido mal" -> good', () {
      expect(
        gradeAnswer(match: MatchKind.none, userOverride: true),
        ReviewRating.good,
      );
    });

    test('override con errata -> good', () {
      expect(
        gradeAnswer(match: MatchKind.typo, userOverride: true),
        ReviewRating.good,
      );
    });
  });

  test('ReviewRating.value coincide con la escala de la BD (1..4)', () {
    expect(ReviewRating.values.map((r) => r.value), [1, 2, 3, 4]);
  });
}
