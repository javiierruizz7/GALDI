/// ¿Ha completado el usuario la primera vez? (lo usa la redirección).
library;

import 'package:galdi/features/profile/domain/profile.dart';

class OnboardingCheck {
  new(this._load);

  final Future<Profile> Function() _load;
  bool _done = false;

  /// Una vez completa se recuerda hasta [reset]. Si falla la red se da por
  /// hecha (sin recordarlo): el inicio mostrará el error con «Reintentar» en
  /// vez de mandar a la primera vez a quien ya la hizo.
  Future<bool> call() async {
    if (_done) return true;
    try {
      return _done = (await _load()).onboarded;
    } on Exception {
      return true;
    }
  }

  /// Al cerrar sesión.
  void reset() => _done = false;
}
