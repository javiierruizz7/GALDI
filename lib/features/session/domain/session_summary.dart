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
    this.xp = 0,
    this.bestCombo = 0,
    this.mode = AnswerMode.text,
    this.goldStamps = const [],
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

  /// XP ganados en la sesión.
  final int xp;

  /// Mayor número de aciertos seguidos.
  final int bestCombo;

  /// `voice` si alguna respuesta fue por voz.
  final AnswerMode mode;

  /// Palabras que pasaron a dominadas en esta sesión.
  final List<SessionCard> goldStamps;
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
