import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/auth/data/auth_repository.dart';
import 'package:galdi/features/auth/presentation/forgot_password_screen.dart';
import 'package:galdi/features/auth/presentation/login_screen.dart';
import 'package:galdi/features/auth/presentation/set_password_screen.dart';

import '../../helpers/fake_auth.dart';

Future<FakeAuthRepository> pump(WidgetTester tester, Widget screen) async {
  final repo = FakeAuthRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(home: screen),
    ),
  );
  return repo;
}

void main() {
  testWidgets('login: desactiva el botón mientras envía y muestra el error', (
    tester,
  ) async {
    final repo = await pump(tester, const LoginScreen());
    repo
      ..gate = Completer<void>()
      ..error = AuthFailure('Correo o contraseña incorrectos');
    await tester.enterText(find.byKey(const Key('login-email')), 'a@b.c');
    await tester.enterText(find.byKey(const Key('login-password')), 'secreto1');
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    expect(repo.calls, ['signIn:a@b.c:secreto1']);
    final button = tester.widget<FilledButton>(
      find.descendant(
        of: find.byKey(const Key('login-submit')),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
    repo.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Correo o contraseña incorrectos'), findsOneWidget);
  });

  testWidgets('olvidé la contraseña: envía y confirma', (tester) async {
    final repo = await pump(tester, const ForgotPasswordScreen());
    await tester.enterText(find.byType(TextField), 'a@b.c');
    await tester.tap(find.text('Enviar enlace'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['reset:a@b.c']);
    expect(find.text('Te hemos enviado un correo'), findsOneWidget);
  });

  testWidgets('crear contraseña: mínimo 8 y que coincidan', (tester) async {
    final repo = await pump(tester, const SetPasswordScreen());
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'corta');
    await tester.enterText(fields.at(1), 'corta');
    await tester.tap(find.text('Guardar contraseña'));
    await tester.pump();
    expect(find.text('Mínimo 8 caracteres'), findsOneWidget);
    await tester.enterText(fields.at(0), 'larguisima');
    await tester.enterText(fields.at(1), 'distinta1');
    await tester.tap(find.text('Guardar contraseña'));
    await tester.pump();
    expect(find.text('No coinciden'), findsOneWidget);
    expect(repo.calls, isEmpty);
    await tester.enterText(fields.at(1), 'larguisima');
    await tester.tap(find.text('Guardar contraseña'));
    await tester.pumpAndSettle();
    expect(repo.calls, ['setPassword:larguisima']);
  });
}
