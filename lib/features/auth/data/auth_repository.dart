/// Acceso: invitación, inicio de sesión y contraseñas (Supabase Auth).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/features/auth/domain/auth_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Error con un mensaje listo para enseñar al usuario.
class AuthFailure implements Exception {
  new(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class AuthRepository {
  Stream<AuthStatus> watch();
  AuthStatus get status;
  Future<void> signIn(String email, String password);
  Future<void> signOut();
  Future<void> sendPasswordReset(String email);
  Future<void> setPassword(String password);
}

/// Se sobreescribe en `main` con [SupabaseAuthRepository].
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw UnimplementedError('authRepositoryProvider sin inicializar'),
);

class SupabaseAuthRepository implements AuthRepository {
  /// [openedFromLink]: la app se abrió desde un enlace de invitación o de
  /// recuperación (se comprueba la URL antes de inicializar Supabase).
  new(this._auth, {required bool openedFromLink, required this.redirectUrl})
    : _needsPassword = openedFromLink {
    _sub = _auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery) {
        _needsPassword = true;
      }
      if (state.event == AuthChangeEvent.signedOut) _needsPassword = false;
      _changes.add(status);
    });
  }

  /// ¿La URL es la de un enlace de invitación o de recuperación?
  static bool isPasswordLink(Uri url) {
    final s = url.toString();
    return s.contains('type=invite') || s.contains('type=recovery');
  }

  final GoTrueClient _auth;
  final String redirectUrl;
  final _changes = StreamController<AuthStatus>.broadcast();
  late final StreamSubscription<AuthState> _sub;
  bool _needsPassword;

  @override
  AuthStatus get status {
    if (_auth.currentSession == null) return AuthStatus.signedOut;
    return _needsPassword ? AuthStatus.needsPassword : AuthStatus.signedIn;
  }

  @override
  Stream<AuthStatus> watch() => _changes.stream;

  @override
  Future<void> signIn(String email, String password) => _guard(
    () => _auth.signInWithPassword(email: email.trim(), password: password),
  );

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  Future<void> sendPasswordReset(String email) => _guard(
    () => _auth.resetPasswordForEmail(email.trim(), redirectTo: redirectUrl),
  );

  @override
  Future<void> setPassword(String password) async {
    await _guard(() => _auth.updateUser(UserAttributes(password: password)));
    _needsPassword = false;
    _changes.add(status);
  }

  Future<void> dispose() => _sub.cancel();

  static Future<void> _guard(Future<Object?> Function() action) async {
    try {
      await action();
    } on AuthException catch (e) {
      throw AuthFailure(authMessage(e));
    } on Exception {
      throw AuthFailure('Sin conexión. Inténtalo de nuevo.');
    }
  }
}

/// Mensaje en español para un error de Supabase Auth.
String authMessage(AuthException e) {
  final m = e.message.toLowerCase();
  if (m.contains('invalid login credentials')) {
    return 'Correo o contraseña incorrectos';
  }
  if (m.contains('same') && m.contains('password')) {
    return 'La contraseña nueva debe ser distinta de la anterior';
  }
  if (m.contains('rate') || e.statusCode == '429') {
    return 'Demasiados intentos. Espera un poco.';
  }
  return 'No se ha podido completar. Inténtalo de nuevo.';
}
