/// Adaptador entre nuestros tipos y el paquete `fsrs`.
library;

import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:galdi/features/flashcards/domain/card_progress.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';

class FsrsScheduler {
  new({bool enableFuzzing = true})
    : _scheduler = fsrs.Scheduler(enableFuzzing: enableFuzzing);

  final fsrs.Scheduler _scheduler;

  /// Aplica un repaso con nota [rating] en el instante [now].
  ///
  /// `reps` sube siempre; `lapses` sube con `again` en fase `review`.
  /// Devuelve una tarjeta nueva (no modifica [card]); fechas en UTC.
  CardProgress review(CardProgress card, ReviewRating rating, DateTime now) {
    final utcNow = now.toUtc();
    final result = _scheduler.reviewCard(
      fsrs.Card(
        cardId: card.conceptId,
        state: _toFsrsState(card.phase),
        step: card.step,
        stability: card.stability,
        difficulty: card.difficulty,
        due: card.due.toUtc(),
        lastReview: card.lastReview?.toUtc(),
      ),
      fsrs.Rating.fromValue(rating.value),
      reviewDateTime: utcNow,
    );
    final next = result.card;
    final lapsed =
        rating == ReviewRating.again && card.phase == CardPhase.review;

    return CardProgress(
      conceptId: card.conceptId,
      stability: next.stability,
      difficulty: next.difficulty,
      due: next.due.toUtc(),
      phase: _fromFsrsState(next.state),
      step: next.step,
      reps: card.reps + 1,
      lapses: card.lapses + (lapsed ? 1 : 0),
      lastReview: utcNow,
    );
  }

  static fsrs.State _toFsrsState(CardPhase phase) => switch (phase) {
    CardPhase.learning => fsrs.State.learning,
    CardPhase.review => fsrs.State.review,
    CardPhase.relearning => fsrs.State.relearning,
  };

  static CardPhase _fromFsrsState(fsrs.State state) => switch (state) {
    fsrs.State.learning => CardPhase.learning,
    fsrs.State.review => CardPhase.review,
    fsrs.State.relearning => CardPhase.relearning,
  };
}
