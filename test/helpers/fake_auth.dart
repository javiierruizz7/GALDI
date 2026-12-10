import 'dart:async';

import 'package:galdi/features/auth/data/auth_repository.dart';
import 'package:galdi/features/auth/domain/auth_status.dart';

class FakeAuthRepository implements AuthRepository {
  final _changes = StreamController<AuthStatus>.broadcast();
  AuthStatus current = AuthStatus.signedOut;
  final calls = <String>[];

  /// Si no es null, signIn/sendPasswordReset/setPassword esperan a que se
  /// complete y lanzan [error] si se ha puesto.
  Completer<void>? gate;
  AuthFailure? error;

  Future<void> _run(String call) async {
    calls.add(call);
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
  }

  @override
  AuthStatus get status => current;

  @override
  Stream<AuthStatus> watch() => _changes.stream;

  @override
  Future<void> signIn(String email, String password) =>
      _run('signIn:$email:$password');

  @override
  Future<void> signOut() => _run('signOut');

  @override
  Future<void> sendPasswordReset(String email) => _run('reset:$email');

  @override
  Future<void> setPassword(String password) => _run('setPassword:$password');
}
