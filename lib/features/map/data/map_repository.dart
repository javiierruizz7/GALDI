/// Datos del mapa y de la racha.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/supabase_providers.dart';
import 'package:galdi/features/map/domain/island.dart';
import 'package:galdi/features/map/domain/world_map.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StreakInfo {
  const new({required this.current, required this.practicedToday});

  final int current;
  final bool practicedToday;
}

abstract interface class MapRepository {
  Future<WorldMap> load();
  Future<StreakInfo> streak();

  /// Días (locales) con alguna sesión terminada entre [from] y [to].
  Future<List<DateTime>> practiceDays(DateTime from, DateTime to);
}

final mapRepositoryProvider = Provider<MapRepository>(
  (ref) => SupabaseMapRepository(ref.watch(supabaseClientProvider)),
);

final FutureProvider<WorldMap> worldMapProvider =
    FutureProvider.autoDispose<WorldMap>(
      (ref) => ref.watch(mapRepositoryProvider).load(),
    );

final FutureProvider<StreakInfo> streakProvider =
    FutureProvider.autoDispose<StreakInfo>(
      (ref) => ref.watch(mapRepositoryProvider).streak(),
    );

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class SupabaseMapRepository implements MapRepository {
  new(this._db);

  final SupabaseClient _db;

  @override
  Future<WorldMap> load() async {
    final rows = await _db.rpc<List<dynamic>>(
      'get_map',
      params: {'p_source': kSourceLang, 'p_target': kTargetLang},
    );
    return WorldMap.fromIslands([
      for (final r in rows) Island.fromRow(r as Map<String, dynamic>),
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
