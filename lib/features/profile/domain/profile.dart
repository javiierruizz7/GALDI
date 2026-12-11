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

  /// Nivel de inicio del curso es→en (null si aún no lo ha elegido).
  final String? startLevel;
  final String tz;

  /// No aparece en el ranking de los demás.
  final bool hideFromRanking;

  /// Ha terminado la primera vez (nick y nivel de inicio).
  bool get onboarded => nickname != null && startLevel != null;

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
