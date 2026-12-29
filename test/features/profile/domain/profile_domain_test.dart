import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/profile/domain/nickname.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';

void main() {
  group('validateNickname', () {
    test('longitud', () {
      expect(validateNickname('ab'), NicknameCheck.tooShort);
      expect(validateNickname('a' * 21), NicknameCheck.tooLong);
      expect(validateNickname('abc'), NicknameCheck.ok);
      expect(validateNickname('a' * 20), NicknameCheck.ok);
    });
    test('caracteres', () {
      expect(validateNickname('hola mundo'), NicknameCheck.invalidChars);
      expect(validateNickname('ñu_ñu'), NicknameCheck.invalidChars);
      expect(validateNickname('x!x'), NicknameCheck.invalidChars);
      expect(validateNickname('Marinera_99'), NicknameCheck.ok);
    });
    test('reservados sin distinguir mayúsculas', () {
      expect(validateNickname('Admin'), NicknameCheck.reserved);
      expect(validateNickname('GALDI'), NicknameCheck.reserved);
      expect(reservedNicknames, contains('soporte'));
      expect(reservedNicknames.length, 14);
    });
    test('recorta espacios', () {
      expect(validateNickname(' marinera '), NicknameCheck.ok);
    });
  });

  group('Vehicle', () {
    test('libres al empezar: barco, avión y globo', () {
      expect(Vehicle.values.where((v) => v.freeAtStart).toSet(), {
        Vehicle.boat,
        Vehicle.plane,
        Vehicle.balloon,
      });
    });
    test('valores de la BD', () {
      expect(Vehicle.values.map((v) => v.dbValue), [
        'boat',
        'plane',
        'balloon',
        'submarine',
        'train',
      ]);
      expect(Vehicle.fromDb('plane'), Vehicle.plane);
      expect(Vehicle.fromDb('ufo'), Vehicle.boat);
      expect(VehicleColor.values.map((c) => c.dbValue), [
        'orange',
        'teal',
        'pink',
        'violet',
        'yellow',
        'navy',
        'gold',
        'night',
      ]);
      expect(VehicleColor.fromDb('black'), VehicleColor.orange);
    });
  });
}
