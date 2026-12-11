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

/// Convierte el resultado de la corrección del **primer intento** en nota FSRS.
///
/// - Acierto exacto -> good; con errata -> hard; fallo o «No lo sé» -> again.
/// - [userOverride] («Me ha entendido mal») cuenta como acierto -> good.
///
/// El reintento dentro de la sesión no se califica: no llega a FSRS.
ReviewRating gradeAnswer({
  required MatchKind match,
  bool userOverride = false,
}) {
  if (userOverride) return ReviewRating.good;
  return switch (match) {
    MatchKind.exact => ReviewRating.good,
    MatchKind.typo => ReviewRating.hard,
    MatchKind.none => ReviewRating.again,
  };
}
