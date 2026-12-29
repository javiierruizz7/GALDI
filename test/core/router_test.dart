import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/router.dart';
import 'package:galdi/features/auth/domain/auth_status.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('authRedirect', () {
    String? r(AuthStatus s, {bool onboarded = true, String at = '/practice'}) =>
        authRedirect(status: s, onboarded: onboarded, location: at);

    test('sin sesión -> /login (salvo pantallas públicas)', () {
      expect(r(AuthStatus.signedOut), '/login');
      expect(r(AuthStatus.signedOut, at: '/login'), isNull);
      expect(r(AuthStatus.signedOut, at: '/forgot-password'), isNull);
    });
    test('invitación o recuperación pendiente -> /set-password', () {
      expect(r(AuthStatus.needsPassword), '/set-password');
      expect(r(AuthStatus.needsPassword, at: '/set-password'), isNull);
    });
    test('con sesión y sin terminar la primera vez -> /onboarding', () {
      expect(r(AuthStatus.signedIn, onboarded: false), '/onboarding');
      expect(
        r(AuthStatus.signedIn, onboarded: false, at: '/onboarding'),
        isNull,
      );
    });
    test('completo: fuera de login/onboarding -> /practice', () {
      expect(r(AuthStatus.signedIn, at: '/login'), '/practice');
      expect(r(AuthStatus.signedIn, at: '/onboarding'), '/practice');
      expect(r(AuthStatus.signedIn, at: '/progress'), isNull);
    });
  });

  Future<GoRouter> pumpRouter(
    WidgetTester tester,
    AuthStatus status, {
    bool onboarded = true,
  }) async {
    final auth = StreamController<AuthStatus>.broadcast();
    addTearDown(auth.close);
    final router = buildRouter(
      authChanges: auth.stream,
      currentAuth: () => status,
      isOnboarded: () async => onboarded,
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  String path(GoRouter r) => r.routerDelegate.currentConfiguration.uri.path;

  testWidgets('sin sesión acaba en /login', (tester) async {
    final router = await pumpRouter(tester, AuthStatus.signedOut);
    expect(path(router), '/login');
  });

  testWidgets('sin nick acaba en /onboarding', (tester) async {
    final router = await pumpRouter(
      tester,
      AuthStatus.signedIn,
      onboarded: false,
    );
    expect(path(router), '/onboarding');
  });

  testWidgets('completo: tarjetas con barra de 5 destinos', (tester) async {
    final router = await pumpRouter(tester, AuthStatus.signedIn);
    expect(path(router), '/practice');
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.destinations.map((d) => (d as NavigationDestination).label), [
      'Tarjetas',
      'Estructuras',
      'Progreso',
      'Ranking',
      'Perfil',
    ]);
  });
}
