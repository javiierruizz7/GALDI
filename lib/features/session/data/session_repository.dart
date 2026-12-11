/// Acceso a la BD de una sesión: construirla, registrar y terminar.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/supabase_providers.dart';
import 'package:galdi/features/flashcards/domain/card_progress.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:galdi/features/session/domain/session_summary.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Un repaso del primer intento, con los campos de `record_review`.
class ReviewRecord {
  const new({
    required this.reviewId,
    required this.conceptId,
    required this.mode,
    required this.rating,
    required this.answer,
    required this.correct,
    required this.msElapsed,
    required this.next,
    required this.sessionId,
  });

  /// uuid v4: hace idempotente el reintento de red.
  final String reviewId;
  final int conceptId;
  final AnswerMode mode;
  final ReviewRating rating;
  final String answer;
  final bool correct;
  final int msElapsed;
  final CardProgress next;
  final String sessionId;
}

abstract interface class SessionRepository {
  Future<List<SessionCard>> buildLesson(int lessonId);
  Future<List<SessionCard>> buildPractice(PracticeRequest r);
  Future<List<SessionCard>> buildReview(ReviewRequest r);
  Future<Map<int, CardProgress>> loadStates(List<int> conceptIds);
  Future<void> start(String sessionId, String kind, int? lessonId);
  Future<void> record(ReviewRecord r);

  /// Termina la sesión y devuelve los códigos de los logros nuevos.
  Future<List<String>> finish(String sessionId, SessionSummary s);
}

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => SupabaseSessionRepository(ref.watch(supabaseClientProvider)),
);

class SupabaseSessionRepository implements SessionRepository {
  new(this._db);

  final SupabaseClient _db;

  List<SessionCard> _cards(List<dynamic> rows) => [
    for (final r in rows) SessionCard.fromRow(r as Map<String, dynamic>),
  ];

  @override
  Future<List<SessionCard>> buildLesson(int lessonId) async => _cards(
    await _db.rpc<List<dynamic>>(
      'build_lesson_session',
      params: {
        'p_source': kSourceLang,
        'p_target': kTargetLang,
        'p_lesson_id': lessonId,
      },
    ),
  );

  @override
  Future<List<SessionCard>> buildReview(ReviewRequest r) async => _cards(
    await _db.rpc<List<dynamic>>(
      'build_session',
      params: {
        'p_source': kSourceLang,
        'p_target': kTargetLang,
        'p_count': r.count,
        'p_levels': r.levels.isEmpty ? null : r.levels,
        'p_topics': r.topics.isEmpty ? null : r.topics,
        'p_pos': r.pos.isEmpty ? null : r.pos,
        'p_new_lesson_id': r.newLessonId,
      },
    ),
  );

  @override
  Future<List<SessionCard>> buildPractice(PracticeRequest r) async => _cards(
    await _db.rpc<List<dynamic>>(
      'build_practice',
      params: {
        'p_source': kSourceLang,
        'p_target': kTargetLang,
        'p_count': r.count,
        'p_levels': PracticeFilter.param(r.filter.levels),
        'p_topics': PracticeFilter.param(r.filter.topics),
        'p_pos': PracticeFilter.param(r.filter.pos),
      },
    ),
  );

  @override
  Future<Map<int, CardProgress>> loadStates(List<int> conceptIds) async {
    if (conceptIds.isEmpty) return {};
    final rows = await _db
        .from('card_states')
        .select()
        .eq('source_lang', kSourceLang)
        .eq('target_lang', kTargetLang)
        .eq('activity', 'flashcard')
        .inFilter('concept_id', conceptIds);
    return {
      for (final r in rows)
        (r['concept_id'] as num).toInt(): CardProgress(
          conceptId: (r['concept_id'] as num).toInt(),
          stability: (r['stability'] as num?)?.toDouble(),
          difficulty: (r['difficulty'] as num?)?.toDouble(),
          due: DateTime.parse(r['due'] as String),
          phase: CardPhase.values.byName(r['phase'] as String),
          step: (r['step'] as num?)?.toInt(),
          reps: (r['reps'] as num).toInt(),
          lapses: (r['lapses'] as num).toInt(),
          lastReview: r['last_review'] == null
              ? null
              : DateTime.parse(r['last_review'] as String),
        ),
    };
  }

  @override
  Future<void> start(String sessionId, String kind, int? lessonId) =>
      _db.rpc<void>(
        'start_session',
        params: {
          'p_id': sessionId,
          'p_source': kSourceLang,
          'p_target': kTargetLang,
          'p_kind': kind,
          'p_lesson_id': lessonId,
        },
      );

  @override
  Future<void> record(ReviewRecord r) => _db.rpc<void>(
    'record_review',
    params: {
      'p_review_id': r.reviewId,
      'p_concept_id': r.conceptId,
      'p_source': kSourceLang,
      'p_target': kTargetLang,
      'p_mode': r.mode.name,
      'p_rating': r.rating.value,
      'p_answer': r.answer,
      'p_correct': r.correct,
      'p_ms_elapsed': r.msElapsed,
      'p_stability': r.next.stability,
      'p_difficulty': r.next.difficulty,
      'p_due': r.next.due.toUtc().toIso8601String(),
      'p_phase': r.next.phase.name,
      'p_step': r.next.step,
      'p_reps': r.next.reps,
      'p_lapses': r.next.lapses,
      'p_session_id': r.sessionId,
    },
  );

  @override
  Future<List<String>> finish(String sessionId, SessionSummary s) async {
    final rows = await _db.rpc<List<dynamic>>(
      'finish_session',
      params: {
        'p_id': sessionId,
        'p_cards': s.cards,
        'p_first_try_correct': s.firstTryCorrect,
        'p_recovered': s.recovered,
        'p_failed': s.failed,
        'p_xp': s.xp,
        'p_best_combo': s.bestCombo,
        'p_mode': s.mode.name,
      },
    );
    return [
      for (final r in rows) (r as Map<String, dynamic>)['code'] as String,
    ];
  }
}
