/// Estado de repaso de una tarjeta, tal como se guarda en `card_states`.
library;

/// Fase FSRS. [name] coincide con el texto de la columna `phase`.
enum CardPhase { learning, review, relearning }

class CardProgress {
  const new({
    required this.conceptId,
    required this.due,
    required this.phase,
    required this.reps,
    required this.lapses,
    this.stability,
    this.difficulty,
    this.step,
    this.lastReview,
  });

  /// Tarjeta nunca vista: en learning, paso 0, vence ya.
  factory newCard(int conceptId, DateTime now) => CardProgress(
    conceptId: conceptId,
    due: now,
    phase: CardPhase.learning,
    step: 0,
    reps: 0,
    lapses: 0,
  );

  final int conceptId;
  final double? stability;
  final double? difficulty;
  final DateTime due;
  final CardPhase phase;
  final int? step;
  final int reps;
  final int lapses;
  final DateTime? lastReview;

  /// Dominada: en repaso y con estabilidad de 21 días o más (sello de oro).
  bool get isMastered => phase == CardPhase.review && (stability ?? 0) >= 21;
}
