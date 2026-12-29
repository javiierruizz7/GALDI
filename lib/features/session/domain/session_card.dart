/// Tarjeta de una sesión y qué sesión se pide.
library;

import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/flashcards/domain/word_register.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';

class SessionCard {
  const new({
    required this.conceptId,
    required this.prompt,
    required this.accepted,
    required this.cefr,
    required this.kind,
    this.hint,
    this.exampleSource,
    this.exampleTarget,
    this.ipa,
    this.registers,
  });

  /// Fila de `build_session` / `build_practice`.
  factory fromRow(Map<String, dynamic> r) => SessionCard(
    conceptId: (r['concept_id'] as num).toInt(),
    prompt: r['prompt'] as String,
    hint: r['hint'] as String?,
    accepted: (r['accepted'] as List<dynamic>).cast<String>(),
    exampleSource: r['example_source'] as String?,
    exampleTarget: r['example_target'] as String?,
    cefr: r['cefr'] as String,
    kind: r['kind'] as String,
    ipa: r['ipa'] as String?,
    registers: [
      for (final v in r['registers'] as List<dynamic>? ?? const [])
        WordRegister.fromDb(v as String?),
    ],
  );

  final int conceptId;
  final String prompt;
  final String? hint;

  /// Respuestas aceptadas; la primera es la principal.
  final List<String> accepted;
  final String? exampleSource;
  final String? exampleTarget;
  final String cefr;

  /// 'due' | 'leech' | 'new' | 'seen' (ya vista, en práctica libre).
  final String kind;
  final String? ipa;

  /// Registro de cada respuesta de [accepted], si se conoce.
  final List<WordRegister?>? registers;

  String get answer => accepted.first;

  /// Registro de la respuesta principal.
  WordRegister? get register => registerOf(0);

  WordRegister? registerOf(int i) => registers?.elementAtOrNull(i);
}

/// Qué sesión abrir (se pasa como `extra` de la ruta `/session`).
sealed class SessionRequest {
  const new({required this.mode});

  final AnswerMode mode;

  /// Valor de `practice_sessions.kind`.
  String get kind;
}

/// Repaso del día: lo pendiente y, después, palabras nuevas.
class ReviewRequest extends SessionRequest {
  const new({required this.count, required super.mode});

  final int count;

  @override
  String get kind => 'review';
}

/// Sección de una sesión: tema (slug) o tipo de palabra, y su nombre.
class SessionSection {
  const new({required this.value, required this.label});

  final String value;
  final String label;
}

/// Práctica de una sección o de cualquier filtro.
class PracticeRequest extends SessionRequest {
  const new({
    required this.count,
    required super.mode,
    required this.filter,
    this.section,
  });

  final int count;
  final PracticeFilter filter;
  final SessionSection? section;

  @override
  String get kind => 'practice';
}

/// «Repasar las falladas» al terminar una sesión.
class RetryRequest extends SessionRequest {
  const new(this.cards, {required super.mode});

  final List<SessionCard> cards;

  @override
  String get kind => 'retry';
}
