/// Perfil del usuario y estado de su @nick.
library;

import 'package:galdi/features/profile/domain/vehicle.dart';

enum NicknameStatus {
  ok,
  taken,
  invalid,
  reserved,

  /// Vehículo o color aún no desbloqueado (lo rechaza el servidor).
  locked;

  /// Respuesta de la RPC `nickname_available`.
  static NicknameStatus fromDb(String? value) =>
      NicknameStatus.values.where((s) => s.name == value).firstOrNull ??
      NicknameStatus.invalid;
}

class Profile {
  const new({
    required this.nickname,
    required this.vehicle,
    required this.color,
    required this.startLevel,
    this.tz = 'Europe/Madrid',
    this.hideFromRanking = false,
  });

  final String? nickname;
  final Vehicle vehicle;
  final VehicleColor color;

  /// Último nivel elegido en «Tarjetas»: de él salen las palabras nuevas del
  /// repaso del día (null si aún no ha elegido ninguno: desde A1).
  final String? startLevel;
  final String tz;

  /// No aparece en el ranking de los demás.
  final bool hideFromRanking;

  /// Ha terminado la primera vez: ya tiene nick.
  bool get onboarded => nickname != null;

  Profile copyWith({
    String? nickname,
    Vehicle? vehicle,
    VehicleColor? color,
    String? startLevel,
    bool? hideFromRanking,
  }) => Profile(
    nickname: nickname ?? this.nickname,
    vehicle: vehicle ?? this.vehicle,
    color: color ?? this.color,
    startLevel: startLevel ?? this.startLevel,
    tz: tz,
    hideFromRanking: hideFromRanking ?? this.hideFromRanking,
  );
}
