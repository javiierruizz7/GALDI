import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/profile/data/onboarding_check.dart';
import 'package:galdi/features/profile/domain/profile.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';

Profile profile({String? nick, String? level}) => Profile(
  nickname: nick,
  vehicle: Vehicle.boat,
  color: VehicleColor.orange,
  startLevel: level,
);

void main() {
  test(
    'sin nick → no; con nick → sí, aunque no haya nivel y se recuerda',
    () async {
      var loads = 0;
      var next = profile();
      final check = OnboardingCheck(() async {
        loads++;
        return next;
      });
      expect(await check(), isFalse);
      next = profile(nick: 'a_b');
      expect(await check(), isTrue);
      expect(await check(), isTrue);
      expect(loads, 2, reason: 'una vez completo no se vuelve a pedir');
    },
  );

  test('si falla la red no manda a la primera vez ni lo recuerda', () async {
    var fail = true;
    var loads = 0;
    final check = OnboardingCheck(() async {
      loads++;
      if (fail) throw Exception('sin red');
      return profile();
    });
    expect(await check(), isTrue);
    fail = false;
    expect(await check(), isFalse);
    expect(loads, 2);
  });

  test('reset al cerrar sesión vuelve a consultar', () async {
    var loads = 0;
    final check = OnboardingCheck(() async {
      loads++;
      return profile(nick: 'a_b', level: 'A1');
    });
    await check();
    check.reset();
    await check();
    expect(loads, 2);
  });
}
