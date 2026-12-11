/// Datos de juego del servidor: jugador (XP y logros), ranking semanal,
/// sellos de oro y la opción de ocultarse del ranking.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/supabase_providers.dart';
import 'package:galdi/features/game/domain/levels.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PlayerInfo {
  const new({
    required this.xpTotal,
    required this.xpWeek,
    required this.achievements,
  });

  final int xpTotal;
  final int xpWeek;

  /// Códigos de los logros conseguidos.
  final Set<String> achievements;

  int get level => levelForXp(xpTotal);
}

class RankingRow {
  const new({
    required this.rank,
    required this.nickname,
    required this.vehicle,
    required this.color,
    required this.xp,
    this.isMe = false,
    this.hidden = false,
  });

  factory fromRow(Map<String, dynamic> r) => RankingRow(
    rank: r['rank'] as int,
    nickname: r['nickname'] as String,
    vehicle: Vehicle.fromDb(r['vehicle'] as String),
    color: VehicleColor.fromDb(r['vehicle_color'] as String),
    xp: r['xp'] as int,
    isMe: r['is_me'] as bool,
    hidden: r['hidden'] as bool,
  );

  final int rank;
  final String nickname;
  final Vehicle vehicle;
  final VehicleColor color;
  final int xp;
  final bool isMe;

  /// Oculto del ranking (solo se ve a sí mismo).
  final bool hidden;
}

class GoldStamp {
  const new({
    required this.conceptId,
    required this.prompt,
    required this.answer,
    this.cefr,
    this.masteredAt,
  });

  final int conceptId;
  final String prompt;
  final String answer;
  final String? cefr;
  final DateTime? masteredAt;
}

abstract interface class GameRepository {
  Future<PlayerInfo> player();

  /// Ranking de la semana actual.
  Future<List<RankingRow>> ranking();
  Future<List<GoldStamp>> goldStamps();
  Future<void> setHidden({required bool hidden});
}

class SupabaseGameRepository implements GameRepository {
  new(this._db);

  final SupabaseClient _db;

  @override
  Future<PlayerInfo> player() async {
    final rows = await _db.rpc<List<dynamic>>('get_player');
    final r = rows.single as Map<String, dynamic>;
    return PlayerInfo(
      xpTotal: r['xp_total'] as int,
      xpWeek: r['xp_week'] as int,
      achievements: {...(r['achievements'] as List<dynamic>).cast<String>()},
    );
  }

  @override
  Future<List<RankingRow>> ranking() async {
    final rows = await _db.rpc<List<dynamic>>('get_weekly_ranking');
    return [
      for (final r in rows) RankingRow.fromRow(r as Map<String, dynamic>),
    ];
  }

  @override
  Future<List<GoldStamp>> goldStamps() async {
    final rows = await _db.rpc<List<dynamic>>('get_gold_stamps');
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        GoldStamp(
          conceptId: r['concept_id'] as int,
          prompt: r['prompt'] as String? ?? '',
          answer: r['answer'] as String? ?? '',
          cefr: r['cefr'] as String?,
          masteredAt: r['mastered_at'] == null
              ? null
              : DateTime.parse(r['mastered_at'] as String),
        ),
    ];
  }

  @override
  Future<void> setHidden({required bool hidden}) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw StateError('sin sesión');
    await _db
        .from('profiles')
        .update({'hide_from_ranking': hidden})
        .eq('user_id', uid);
  }
}

final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => SupabaseGameRepository(ref.watch(supabaseClientProvider)),
);

final FutureProvider<PlayerInfo> playerProvider =
    FutureProvider.autoDispose<PlayerInfo>(
      (ref) => ref.watch(gameRepositoryProvider).player(),
    );

final FutureProvider<List<RankingRow>> rankingProvider =
    FutureProvider.autoDispose<List<RankingRow>>(
      (ref) => ref.watch(gameRepositoryProvider).ranking(),
    );

final FutureProvider<List<GoldStamp>> goldStampsProvider =
    FutureProvider.autoDispose<List<GoldStamp>>(
      (ref) => ref.watch(gameRepositoryProvider).goldStamps(),
    );
