/// Calificación automática de una respuesta en la escala de FSRS.
library;

import 'package:galdi/features/flashcards/domain/answer_matcher.dart';

/// Nota del repaso. [value] es el que se guarda en la BD (1..4).
enum ReviewRating {
  again(1),
  hard(2),
  good(3),
  easy(4);

  new(this.value);

  final int value;
}

enum AnswerMode { text, voice }

/// Convierte el resultado de la corrección en nota FSRS.
///
/// - Acierto al primer intento -> good; con errata o al 2º intento -> hard.
/// - Fallo -> again.
/// - [userOverride] ("Me ha entendido mal") cuenta como acierto.
ReviewRating gradeAnswer({
  required MatchKind match,
  required AnswerMode mode,
  required int attempt,
  bool userOverride = false,
}) {
  if (attempt < 1) {
    throw ArgumentError.value(attempt, 'attempt', 'debe ser al menos 1');
  }
  final correct = userOverride || match != MatchKind.none;
  if (!correct) return ReviewRating.again;
  if (match == MatchKind.typo || attempt > 1) return ReviewRating.hard;
  return ReviewRating.good;
}
