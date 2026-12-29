/// Datos de la pestaña «Practicar»: filtros disponibles y diccionario.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/supabase_providers.dart';
import 'package:galdi/features/flashcards/domain/word_register.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Un valor que se puede filtrar (nivel, tema o tipo) y cuántas palabras hay.
class FilterOption {
  const new({
    required this.kind,
    required this.value,
    required this.label,
    required this.words,
  });

  final FilterKind kind;
  final String value;
  final String label;
  final int words;
}

/// Estado de una palabra para el usuario.
enum WordStatus {
  isNew,
  learning,
  learned,
  mastered;

  static WordStatus fromDb(String v) => switch (v) {
    'learning' => learning,
    'learned' => learned,
    'mastered' => mastered,
    _ => isNew,
  };
}

class VocabEntry {
  const new({
    required this.conceptId,
    required this.prompt,
    required this.answer,
    required this.cefr,
    required this.pos,
    required this.status,
    this.ipa,
    this.exampleSource,
    this.exampleTarget,
    this.register,
  });

  final int conceptId;
  final String prompt;
  final String answer;
  final String cefr;
  final String pos;
  final WordStatus status;
  final String? ipa;
  final String? exampleSource;
  final String? exampleTarget;
  final WordRegister? register;
}

class VocabPage {
  const new({required this.items, required this.total});

  final List<VocabEntry> items;

  /// Total de palabras que coinciden (para «Cargar más»).
  final int total;
}

abstract interface class PracticeRepository {
  Future<List<FilterOption>> filters();
  Future<VocabPage> search(
    String query,
    PracticeFilter filter, {
    int offset = 0,
  });
}

/// Tamaño de cada bloque del diccionario.
const vocabPageSize = 30;

class SupabasePracticeRepository implements PracticeRepository {
  new(this._db);

  final SupabaseClient _db;

  @override
  Future<List<FilterOption>> filters() async {
    final rows = await _db.rpc<List<dynamic>>(
      'practice_filters',
      params: {'p_source': kSourceLang, 'p_target': kTargetLang},
    );
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        FilterOption(
          kind: FilterKind.fromDb(r['kind'] as String),
          value: r['value'] as String,
          label: r['label'] as String,
          words: r['words'] as int,
        ),
    ];
  }

  @override
  Future<VocabPage> search(
    String query,
    PracticeFilter filter, {
    int offset = 0,
  }) async {
    final rows = await _db.rpc<List<dynamic>>(
      'search_vocabulary',
      params: {
        'p_source': kSourceLang,
        'p_target': kTargetLang,
        'p_query': query.trim().isEmpty ? null : query.trim(),
        'p_levels': PracticeFilter.param(filter.levels),
        'p_topics': PracticeFilter.param(filter.topics),
        'p_pos': PracticeFilter.param(filter.pos),
        'p_limit': vocabPageSize,
        'p_offset': offset,
      },
    );
    final maps = rows.cast<Map<String, dynamic>>();
    return VocabPage(
      total: maps.isEmpty ? 0 : (maps.first['total'] as num).toInt(),
      items: [
        for (final r in maps)
          VocabEntry(
            conceptId: (r['concept_id'] as num).toInt(),
            prompt: r['prompt'] as String? ?? '',
            answer: r['answer'] as String? ?? '',
            cefr: r['cefr'] as String,
            pos: r['pos'] as String,
            status: WordStatus.fromDb(r['status'] as String),
            ipa: r['ipa'] as String?,
            exampleSource: r['example_source'] as String?,
            exampleTarget: r['example_target'] as String?,
            register: WordRegister.fromDb(r['register'] as String?),
          ),
      ],
    );
  }
}

final practiceRepositoryProvider = Provider<PracticeRepository>(
  (ref) => SupabasePracticeRepository(ref.watch(supabaseClientProvider)),
);

final FutureProvider<List<FilterOption>> practiceFiltersProvider =
    FutureProvider.autoDispose<List<FilterOption>>(
      (ref) => ref.watch(practiceRepositoryProvider).filters(),
    );
