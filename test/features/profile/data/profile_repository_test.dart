import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('errores de la BD al guardar el nick', () {
    expect(
      nicknameStatusFromError(
        const PostgrestException(message: 'x', code: '23505'),
      ),
      NicknameStatus.taken,
    );
    expect(
      nicknameStatusFromError(
        const PostgrestException(message: 'x', code: '23514'),
      ),
      NicknameStatus.invalid,
    );
    expect(
      nicknameStatusFromError(
        const PostgrestException(
          message: 'vehículo o color bloqueado',
          code: '42501',
        ),
      ),
      NicknameStatus.locked,
    );
    expect(
      nicknameStatusFromError(
        const PostgrestException(message: 'x', code: '42501'),
      ),
      isNull,
    );
  });

  test('respuesta de nickname_available', () {
    expect(NicknameStatus.fromDb('ok'), NicknameStatus.ok);
    expect(NicknameStatus.fromDb('taken'), NicknameStatus.taken);
    expect(NicknameStatus.fromDb('reserved'), NicknameStatus.reserved);
    expect(NicknameStatus.fromDb('raro'), NicknameStatus.invalid);
  });

  test('perfil completo = nick y nivel de inicio', () {
    const base = Profile(
      nickname: null,
      vehicle: Vehicle.boat,
      color: VehicleColor.orange,
      startLevel: null,
    );
    expect(base.onboarded, isFalse);
    expect(base.copyWith(nickname: 'marinera').onboarded, isFalse);
    expect(
      base.copyWith(nickname: 'marinera', startLevel: 'A2').onboarded,
      isTrue,
    );
  });
}
