/// Perfil: @nick, vehículo, nivel de inicio y borrado de cuenta.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/supabase_providers.dart';
import 'package:galdi/features/profile/domain/profile.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

export 'package:galdi/features/profile/domain/profile.dart'
    show NicknameStatus, Profile;

abstract interface class ProfileRepository {
  Future<Profile> load();
  Future<NicknameStatus> checkNickname(String nick);
  Future<NicknameStatus> saveIdentity({
    required String nickname,
    required Vehicle vehicle,
    required VehicleColor color,
  });
  Future<void> saveStartLevel(String cefr);
  Future<void> deleteAccount();
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)),
);

/// Traduce el error de la BD al guardar el nick (null si es otro error).
NicknameStatus? nicknameStatusFromError(PostgrestException e) =>
    switch (e.code) {
      '23505' => NicknameStatus.taken,
      '23514' => NicknameStatus.invalid,
      '42501' when e.message.contains('bloqueado') => NicknameStatus.locked,
      _ => null,
    };

class SupabaseProfileRepository implements ProfileRepository {
  new(this._db);

  final SupabaseClient _db;

  String get _uid => _db.auth.currentUser!.id;

  @override
  Future<Profile> load() async {
    final p = await _db
        .from('profiles')
        .select('nickname, vehicle, vehicle_color, tz, hide_from_ranking')
        .eq('user_id', _uid)
        .single();
    final course = await _db
        .from('user_courses')
        .select('start_level')
        .eq('user_id', _uid)
        .eq('source_lang', kSourceLang)
        .eq('target_lang', kTargetLang)
        .maybeSingle();
    return Profile(
      nickname: p['nickname'] as String?,
      vehicle: Vehicle.fromDb(p['vehicle'] as String?),
      color: VehicleColor.fromDb(p['vehicle_color'] as String?),
      startLevel: course?['start_level'] as String?,
      tz: p['tz'] as String? ?? 'Europe/Madrid',
      hideFromRanking: p['hide_from_ranking'] as bool? ?? false,
    );
  }

  @override
  Future<NicknameStatus> checkNickname(String nick) async {
    final r = await _db.rpc<String>(
      'nickname_available',
      params: {'p_nickname': nick.trim()},
    );
    return NicknameStatus.fromDb(r);
  }

  @override
  Future<NicknameStatus> saveIdentity({
    required String nickname,
    required Vehicle vehicle,
    required VehicleColor color,
  }) async {
    try {
      await _db
          .from('profiles')
          .update({
            'nickname': nickname.trim(),
            'vehicle': vehicle.dbValue,
            'vehicle_color': color.dbValue,
          })
          .eq('user_id', _uid);
      return NicknameStatus.ok;
    } on PostgrestException catch (e) {
      final status = nicknameStatusFromError(e);
      if (status == null) rethrow;
      return status;
    }
  }

  @override
  Future<void> saveStartLevel(String cefr) => _db.from('user_courses').upsert({
    'user_id': _uid,
    'source_lang': kSourceLang,
    'target_lang': kTargetLang,
    'start_level': cefr,
  });

  @override
  Future<void> deleteAccount() async {
    await _db.rpc<void>('delete_my_account');
    await _db.auth.signOut();
  }
}

/// Perfil del usuario actual (se invalida al cambiar nick o vehículo).
final FutureProvider<Profile> currentProfileProvider =
    FutureProvider.autoDispose<Profile>(
      (ref) => ref.watch(profileRepositoryProvider).load(),
    );
