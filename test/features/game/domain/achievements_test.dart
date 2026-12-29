import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/game/domain/achievements.dart';
import 'package:galdi/features/game/domain/unlocks.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';

void main() {
  test('18 logros únicos y en orden', () {
    expect(achievements.map((a) => a.code).toList(), [
      'streak_3',
      'streak_7',
      'streak_30',
      'streak_100',
      'learned_50',
      'learned_250',
      'learned_1000',
      'sea_A1',
      'sea_A2',
      'sea_B1',
      'sea_B2',
      'sea_C1',
      'combo_10',
      'combo_25',
      'first_voice',
      'ranking_winner',
      'first_city',
      'archipelago_done',
    ]);
    expect(achievementByCode('streak_7')!.title, 'Una semana a bordo');
    expect(achievementByCode('nope'), isNull);
    expect(achievements.every((a) => a.description.isNotEmpty), isTrue);
  });

  test('desbloqueo de vehículos', () {
    bool v(Vehicle x, {int level = 1, Set<String> earned = const {}}) =>
        isVehicleUnlocked(x, level: level, earned: earned);
    for (final free in [Vehicle.boat, Vehicle.plane, Vehicle.balloon]) {
      expect(v(free), isTrue);
    }
    expect(v(Vehicle.submarine), isFalse);
    expect(v(Vehicle.submarine, earned: {'streak_7'}), isTrue);
    expect(v(Vehicle.train, level: 9), isFalse);
    expect(v(Vehicle.train, level: 10), isTrue);
  });

  test('desbloqueo de colores', () {
    bool c(VehicleColor x, {int level = 1, Set<String> earned = const {}}) =>
        isColorUnlocked(x, level: level, earned: earned);
    for (final free in VehicleColor.values.where((x) => x.freeAtStart)) {
      expect(c(free), isTrue);
    }
    expect(VehicleColor.values.where((x) => x.freeAtStart).length, 6);
    expect(c(VehicleColor.gold, level: 4), isFalse);
    expect(c(VehicleColor.gold, level: 5), isTrue);
    expect(c(VehicleColor.night, level: 50), isFalse);
    expect(c(VehicleColor.night, earned: {'streak_30'}), isTrue);
    expect(VehicleColor.fromDb('gold'), VehicleColor.gold);
  });

  test('pistas de desbloqueo', () {
    expect(unlockHint(Vehicle.train), 'Nv 10');
    expect(unlockHint(Vehicle.submarine), 'logro');
    expect(unlockHint(VehicleColor.gold), 'Nv 5');
    expect(unlockHint(VehicleColor.night), 'logro');
    expect(unlockHint(Vehicle.boat), isNull);
    expect(
      unlockDescription(Vehicle.submarine),
      'Consigue «Una semana a bordo»',
    );
    expect(unlockDescription(Vehicle.train), 'Llega al nivel 10');
  });
}
