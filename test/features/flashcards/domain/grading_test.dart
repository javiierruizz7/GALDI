import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/flashcards/domain/answer_matcher.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';

void main() {
  group('gradeAnswer', () {
    test('texto exacto -> good', () {
      expect(
        gradeAnswer(match: MatchKind.exact, mode: AnswerMode.text, attempt: 1),
        ReviewRating.good,
      );
    });

    test('texto con errata -> hard', () {
      expect(
        gradeAnswer(match: MatchKind.typo, mode: AnswerMode.text, attempt: 1),
        ReviewRating.hard,
      );
    });

    test('voz acierto al primer intento -> good', () {
      expect(
        gradeAnswer(match: MatchKind.exact, mode: AnswerMode.voice, attempt: 1),
        ReviewRating.good,
      );
    });

    test('voz acierto al segundo intento -> hard', () {
      expect(
        gradeAnswer(match: MatchKind.exact, mode: AnswerMode.voice, attempt: 2),
        ReviewRating.hard,
      );
    });

    test('fallo -> again (texto y voz)', () {
      expect(
        gradeAnswer(match: MatchKind.none, mode: AnswerMode.text, attempt: 1),
        ReviewRating.again,
      );
      expect(
        gradeAnswer(match: MatchKind.none, mode: AnswerMode.voice, attempt: 2),
        ReviewRating.again,
      );
    });

    test('"Me ha entendido mal" en el 1er intento -> good', () {
      expect(
        gradeAnswer(
          match: MatchKind.none,
          mode: AnswerMode.voice,
          attempt: 1,
          userOverride: true,
        ),
        ReviewRating.good,
      );
    });

    test('"Me ha entendido mal" en el 2º intento -> hard', () {
      expect(
        gradeAnswer(
          match: MatchKind.none,
          mode: AnswerMode.voice,
          attempt: 2,
          userOverride: true,
        ),
        ReviewRating.hard,
      );
    });

    test('attempt debe ser al menos 1', () {
      expect(
        () => gradeAnswer(
          match: MatchKind.exact,
          mode: AnswerMode.text,
          attempt: 0,
        ),
        throwsArgumentError,
      );
    });
  });

  test('ReviewRating.value coincide con la escala de la BD (1..4)', () {
    expect(ReviewRating.values.map((r) => r.value), [1, 2, 3, 4]);
  });
}
