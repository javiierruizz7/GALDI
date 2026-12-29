/// Progreso por secciones, racha y días practicados.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/supabase_providers.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/progress/domain/section_progress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StreakInfo {
  const new({required this.current, required this.practicedToday});

  final int current;
  final bool practicedToday;
}

abstract interface class ProgressRepository {
  Future<Sections> sections();
  Future<StreakInfo> streak();

  /// Días (locales) con alguna sesión terminada entre [from] y [to].
  Future<List<DateTime>> practiceDays(DateTime from, DateTime to);
}

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => SupabaseProgressRepository(ref.watch(supabaseClientProvider)),
);

final FutureProvider<Sections> sectionsProvider =
    FutureProvider.autoDispose<Sections>(
      (ref) => ref.watch(progressRepositoryProvider).sections(),
    );

final FutureProvider<StreakInfo> streakProvider =
    FutureProvider.autoDispose<StreakInfo>(
      (ref) => ref.watch(progressRepositoryProvider).streak(),
    );

/// Nivel en el que está el usuario (null mientras carga).
final Provider<String?> currentLevelProvider = Provider.autoDispose<String?>((
  ref,
) {
  final profile = ref.watch(currentProfileProvider);
  final sections = ref.watch(sectionsProvider);
  bool pending(AsyncValue<Object> v) => !v.hasValue && !v.hasError;
  if (pending(profile) || pending(sections)) return null;
  final start = profile.value?.startLevel ?? 'A1';
  return sections.value?.currentLevel(start) ?? start;
});

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class SupabaseProgressRepository implements ProgressRepository {
  new(this._db);

  final SupabaseClient _db;

  @override
  Future<Sections> sections() async {
    final rows = await _db.rpc<List<dynamic>>(
      'get_sections',
      params: {'p_source': kSourceLang, 'p_target': kTargetLang},
    );
    return Sections([
      for (final r in rows) SectionProgress.fromRow(r as Map<String, dynamic>),
    ]);
  }

  @override
  Future<StreakInfo> streak() async {
    final rows = await _db.rpc<List<dynamic>>('get_streak');
    final r = rows.first as Map<String, dynamic>;
    return StreakInfo(
      current: (r['current_streak'] as num).toInt(),
      practicedToday: r['practiced_today'] as bool,
    );
  }

  @override
  Future<List<DateTime>> practiceDays(DateTime from, DateTime to) async {
    final rows = await _db.rpc<List<dynamic>>(
      'get_practice_days',
      params: {'p_from': _date(from), 'p_to': _date(to)},
    );
    return [
      for (final r in rows)
        DateTime.parse((r as Map<String, dynamic>)['day'] as String),
    ];
  }
}
