/// Motor de una sesión: corrige, reencola y registra solo el primer intento.
library;

import 'package:galdi/features/flashcards/domain/answer_matcher.dart';
import 'package:galdi/features/flashcards/domain/card_progress.dart';
import 'package:galdi/features/flashcards/domain/fsrs_scheduler.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/game/domain/xp.dart';
import 'package:galdi/features/session/data/session_repository.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:galdi/features/session/domain/session_queue.dart';
import 'package:galdi/features/session/domain/session_summary.dart';
import 'package:uuid/uuid.dart';

/// Resultado de responder la tarjeta actual.
sealed class AnswerFeedback {
  const new(this.card);

  final SessionCard card;
}

class Correct extends AnswerFeedback {
  const new(super.card, this.match);

  /// `exact` o `typo`.
  final MatchKind match;
}

class Wrong extends AnswerFeedback {
  const new(super.card, {this.heard});

  /// Lo que se reconoció o escribió; null con «No lo sé».
  final String? heard;
}

/// En voz no se oyó nada: no cuenta, se vuelve a escuchar.
class NothingHeard extends AnswerFeedback {
  const new(super.card);
}

/// No se pudo guardar un repaso tras reintentarlo.
class SessionNetworkError implements Exception {
  const new(this.cause);

  final Object cause;

  @override
  String toString() => 'SessionNetworkError($cause)';
}

class SessionEngine {
  new({
    required List<SessionCard> cards,
    required this._states,
    required this._repo,
    required this.sessionId,
    required this.mode,
    FsrsScheduler? scheduler,
    DateTime Function()? now,
  }) : _scheduler = scheduler ?? FsrsScheduler(),
       _now = now ?? DateTime.now,
       _cards = _unique(cards) {
    _queue = SessionQueue(_cards.keys.toList());
    _startedAt = _now();
    _cardShownAt = _startedAt;
  }

  final String sessionId;

  /// Modo con el que se responde ahora; «Escribir» lo cambia a texto.
  /// `submitText` y `submitSpoken` fijan el modo de cada respuesta.
  AnswerMode mode;
  AnswerMode _answerMode = AnswerMode.text;
  final SessionRepository _repo;
  final Map<int, CardProgress> _states;
  final FsrsScheduler _scheduler;
  final DateTime Function() _now;
  final Map<int, SessionCard> _cards;
  late final SessionQueue _queue;
  late final DateTime _startedAt;
  late DateTime _cardShownAt;
  DateTime? _finishedAt;

  // Respuesta pendiente de la tarjeta actual (se califica en next()).
  AnswerFeedback? _feedback;
  String _answer = '';
  bool _override = false;

  final _score = SessionScore();
  int? _lastXp;
  bool _anyVoice = false;
  final _gold = <int>[];

  /// XP de la sesión hasta ahora.
  int get xp => _score.xp;

  /// Aciertos seguidos ahora mismo.
  int get combo => _score.combo;

  /// XP de la última respuesta confirmada (null antes de la primera).
  int? get lastXp => _lastXp;

  /// Una tarjeta por concepto (se queda la primera), en orden.
  static Map<int, SessionCard> _unique(List<SessionCard> cards) {
    final out = <int, SessionCard>{};
    for (final c in cards) {
      out.putIfAbsent(c.conceptId, () => c);
    }
    return out;
  }

  SessionCard? get current {
    final id = _queue.current;
    return id == null ? null : _cards[id];
  }

  /// 1 la primera vez que sale la tarjeta; 2 en el reintento.
  int get attempt => _queue.attempt;
  int get settled => _queue.settled;
  int get total => _queue.total;
  bool get isFinished => _queue.isFinished;

  /// Respuesta dada a la tarjeta actual (null si aún no se ha respondido).
  AnswerFeedback? get feedback => _feedback;

  SessionCard _requireOpen() {
    final c = current;
    if (c == null) throw StateError('la sesión ha terminado');
    if (_feedback != null) throw StateError('tarjeta ya respondida');
    return c;
  }

  AnswerFeedback submitText(String text) {
    final c = _requireOpen();
    final m = matchTyped(text, c.accepted);
    _answer = text;
    _answerMode = AnswerMode.text;
    return _feedback = m.kind == MatchKind.none
        ? Wrong(c, heard: text.trim())
        : Correct(c, m.kind);
  }

  AnswerFeedback submitSpoken(List<String> alternatives) {
    final c = _requireOpen();
    final heard = [
      for (final a in alternatives)
        if (a.trim().isNotEmpty) a.trim(),
    ];
    if (heard.isEmpty) return NothingHeard(c);
    final m = matchSpoken(heard, c.accepted);
    _answerMode = AnswerMode.voice;
    _answer = m.kind == MatchKind.none
        ? heard.first
        : (m.matched ?? heard.first);
    return _feedback = m.kind == MatchKind.none
        ? Wrong(c, heard: heard.first)
        : Correct(c, m.kind);
  }

  AnswerFeedback dontKnow() {
    final c = _requireOpen();
    _answer = '';
    _answerMode = mode;
    return _feedback = Wrong(c);
  }

  /// Tras un fallo reconocido por voz se puede marcar como correcto.
  bool get canOverride {
    final f = _feedback;
    return f is Wrong &&
        f.heard != null &&
        _answerMode == AnswerMode.voice &&
        !_override;
  }

  bool get overridden => _override;

  /// «Me ha entendido mal»: solo tras un fallo reconocido por voz.
  void overrideCorrect() {
    final f = _feedback;
    if (f is! Wrong || f.heard == null || _answerMode != AnswerMode.voice) {
      throw StateError('solo tras un fallo en voz');
    }
    _override = true;
  }

  /// Califica y registra (solo el primer intento) y pasa a la siguiente.
  /// Si no se puede guardar ni al reintentar, lanza [SessionNetworkError] y
  /// la tarjeta sigue respondida: se puede volver a llamar.
  Future<void> next() async {
    final c = current;
    final f = _feedback;
    if (c == null || f == null) throw StateError('nada que confirmar');
    final correct = f is Correct || _override;
    if (attempt == 1) {
      final now = _now();
      final rating = gradeAnswer(
        match: f is Correct ? f.match : MatchKind.none,
        userOverride: _override,
      );
      final before =
          _states[c.conceptId] ?? CardProgress.newCard(c.conceptId, now);
      final record = ReviewRecord(
        reviewId: _pendingId ??= const Uuid().v4(),
        conceptId: c.conceptId,
        mode: _answerMode,
        rating: rating,
        answer: _answer,
        correct: correct,
        msElapsed: now.difference(_cardShownAt).inMilliseconds,
        next: _scheduler.review(before, rating, now),
        sessionId: sessionId,
      );
      await _save(record);
      if (record.next.isMastered && !before.isMastered) _gold.add(c.conceptId);
    }
    if (_answerMode == AnswerMode.voice) _anyVoice = true;
    _lastXp = _score.add(
      result: _override
          ? AnswerResult.exact
          : switch (f) {
              Correct(match: MatchKind.exact) => AnswerResult.exact,
              Correct() => AnswerResult.typo,
              _ => AnswerResult.wrong,
            },
      attempt: attempt,
      isNew: c.kind == 'new' && attempt == 1,
    );
    _queue.answer(correct: correct);
    _feedback = null;
    _override = false;
    _pendingId = null;
    _answer = '';
    _cardShownAt = _now();
    if (isFinished) _finishedAt = _cardShownAt;
  }

  String? _pendingId;

  Future<void> _save(ReviewRecord r) async {
    try {
      await _repo.record(r);
    } on Exception {
      try {
        await _repo.record(r);
      } on Exception catch (e) {
        throw SessionNetworkError(e);
      }
    }
  }

  SessionSummary get summary {
    final out = _queue.outcomes;
    List<SessionCard> where(bool Function(CardOutcome) test) => [
      for (final e in out.entries)
        if (test(e.value)) _cards[e.key]!,
    ];
    return SessionSummary(
      cards: total,
      firstTryCorrect: out.values
          .where((o) => o == CardOutcome.firstTry)
          .length,
      recovered: out.values.where((o) => o == CardOutcome.recovered).length,
      failed: out.values.where((o) => o == CardOutcome.failed).length,
      duration: (_finishedAt ?? _now()).difference(_startedAt),
      failedCards: where((o) => o == CardOutcome.failed),
      stamped: where((o) => o != CardOutcome.failed),
      xp: _score.xp,
      bestCombo: _score.bestCombo,
      mode: _anyVoice ? AnswerMode.voice : AnswerMode.text,
      goldStamps: [for (final id in _gold) _cards[id]!],
    );
  }
}
