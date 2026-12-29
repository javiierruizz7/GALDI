/// Tarjeta de una sesión y qué sesión se pide.
library;

import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/flashcards/domain/word_register.dart';
import 'package:galdi/features/map/domain/island.dart';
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
    this.lessonId,
    this.registers,
  });

  /// Fila de `build_session` / `build_lesson_session`.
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
    lessonId: (r['lesson_id'] as num?)?.toInt(),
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
  final int? lessonId;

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

/// Lección de una isla.
class LessonRequest extends SessionRequest {
  const new(this.island, {required super.mode});

  final Island island;

  @override
  String get kind => 'lesson';
}

/// Repaso del día («Practicar») o personalizado.
class ReviewRequest extends SessionRequest {
  const new({
    required this.count,
    required super.mode,
    this.levels = const [],
    this.topics = const [],
    this.pos = const [],
    this.newLessonId,
  });

  final int count;
  final List<String> levels;
  final List<String> topics;
  final List<String> pos;

  /// Isla de la que salen las palabras nuevas (el siguiente destino).
  final int? newLessonId;

  bool get isCustom => levels.isNotEmpty || topics.isNotEmpty || pos.isNotEmpty;

  @override
  String get kind => isCustom ? 'custom' : 'review';
}

/// Práctica libre (pestaña «Practicar»): cualquier palabra del filtro.
class PracticeRequest extends SessionRequest {
  const new({required this.count, required super.mode, required this.filter});

  final int count;
  final PracticeFilter filter;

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
