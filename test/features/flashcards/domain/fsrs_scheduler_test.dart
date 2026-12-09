import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/flashcards/domain/card_progress.dart';
import 'package:galdi/features/flashcards/domain/fsrs_scheduler.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';

void main() {
  final now = DateTime.utc(2026, 12, 9, 10);
  final scheduler = FsrsScheduler(enableFuzzing: false);

  CardProgress reviewCard() => CardProgress(
    conceptId: 42,
    stability: 10,
    difficulty: 5,
    due: now,
    phase: CardPhase.review,
    reps: 4,
    lapses: 0,
    lastReview: now.subtract(const Duration(days: 10)),
  );

  group('CardProgress.newCard', () {
    test('empieza en learning, sin repasos y vence ya', () {
      final card = CardProgress.newCard(42, now);
      expect(card.conceptId, 42);
      expect(card.phase, CardPhase.learning);
      expect(card.step, 0);
      expect(card.reps, 0);
      expect(card.lapses, 0);
      expect(card.due, now);
      expect(card.stability, isNull);
      expect(card.lastReview, isNull);
    });
  });

  group('FsrsScheduler.review', () {
    test('tarjeta nueva + good: vence más tarde, 1 repaso', () {
      final next = scheduler.review(
        CardProgress.newCard(42, now),
        ReviewRating.good,
        now,
      );
      expect(next.conceptId, 42);
      expect(next.due.isAfter(now), isTrue);
      expect(next.reps, 1);
      expect(next.lapses, 0);
      expect(next.lastReview, now);
      expect(next.stability, isNotNull);
      expect(next.difficulty, isNotNull);
    });

    test('tarjeta en review + again: pasa a relearning y suma un lapso', () {
      final next = scheduler.review(reviewCard(), ReviewRating.again, now);
      expect(next.phase, CardPhase.relearning);
      expect(next.lapses, 1);
      expect(next.reps, 5);
    });

    test('again en learning no cuenta como lapso', () {
      final next = scheduler.review(
        CardProgress.newCard(42, now),
        ReviewRating.again,
        now,
      );
      expect(next.lapses, 0);
      expect(next.phase, CardPhase.learning);
    });

    test('good programa más lejos que hard', () {
      final good = scheduler.review(reviewCard(), ReviewRating.good, now);
      final hard = scheduler.review(reviewCard(), ReviewRating.hard, now);
      expect(good.due.isAfter(hard.due), isTrue);
    });

    test('sin fuzzing es determinista', () {
      final a = scheduler.review(reviewCard(), ReviewRating.good, now);
      final b = scheduler.review(reviewCard(), ReviewRating.good, now);
      expect(a.due, b.due);
      expect(a.stability, b.stability);
      expect(a.difficulty, b.difficulty);
    });

    test('acepta una hora local y guarda en UTC', () {
      final next = scheduler.review(
        CardProgress.newCard(42, now),
        ReviewRating.good,
        now.toLocal(),
      );
      expect(next.lastReview!.isUtc, isTrue);
      expect(next.lastReview, now);
      expect(next.due.isUtc, isTrue);
    });

    test('no modifica la tarjeta de entrada', () {
      final card = reviewCard();
      scheduler.review(card, ReviewRating.again, now);
      expect(card.phase, CardPhase.review);
      expect(card.lapses, 0);
      expect(card.reps, 4);
    });
  });

  test('CardPhase.name coincide con el texto de la BD', () {
    expect(CardPhase.values.map((p) => p.name), [
      'learning',
      'review',
      'relearning',
    ]);
  });
}
