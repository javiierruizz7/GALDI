/// Qué vehículos y colores se pueden elegir. Mismas reglas que
/// `public.vehicle_allowed` en la BD.
library;

import 'package:galdi/features/game/domain/achievements.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';

/// Nivel o logro que desbloquea cada elemento no libre.
const _byLevel = <Object, int>{Vehicle.train: 10, VehicleColor.gold: 5};
const _byAchievement = <Object, String>{
  Vehicle.submarine: 'streak_7',
  VehicleColor.night: 'streak_30',
};

bool _unlocked(Object item, int level, Set<String> earned) {
  final l = _byLevel[item];
  if (l != null) return level >= l;
  final a = _byAchievement[item];
  if (a != null) return earned.contains(a);
  return true;
}

bool isVehicleUnlocked(
  Vehicle v, {
  required int level,
  required Set<String> earned,
}) => _unlocked(v, level, earned);

bool isColorUnlocked(
  VehicleColor c, {
  required int level,
  required Set<String> earned,
}) => _unlocked(c, level, earned);

/// Etiqueta corta para un elemento bloqueado («Nv 10», «logro»); null si es
/// libre.
String? unlockHint(Object item) {
  final l = _byLevel[item];
  if (l != null) return 'Nv $l';
  return _byAchievement.containsKey(item) ? 'logro' : null;
}

/// Explicación larga de cómo se desbloquea; null si es libre.
String? unlockDescription(Object item) {
  final l = _byLevel[item];
  if (l != null) return 'Llega al nivel $l';
  final a = _byAchievement[item];
  return a == null ? null : 'Consigue «${achievementByCode(a)!.title}»';
}
