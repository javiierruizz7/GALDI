/// Resumen de una sesión terminada (lo muestra el diario de viaje).
library;

import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/session/domain/session_card.dart';

class SessionSummary {
  const new({
    required this.cards,
    required this.firstTryCorrect,
    required this.recovered,
    required this.failed,
    required this.duration,
    required this.failedCards,
    required this.stamped,
  });

  final int cards;
  final int firstTryCorrect;
  final int recovered;
  final int failed;
  final Duration duration;

  /// Falladas dos veces: las que ofrece «Repasar las falladas».
  final List<SessionCard> failedCards;

  /// Acertadas a la primera o recuperadas: llevan sello en el diario.
  final List<SessionCard> stamped;
}

/// Lo que recibe el diario de viaje (`extra` de `/journal`).
class FinishedSession {
  const new({
    required this.sessionId,
    required this.summary,
    required this.mode,
  });

  final String sessionId;
  final SessionSummary summary;

  /// Modo de la sesión, para «Repasar las falladas».
  final AnswerMode mode;
}
