import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/auth/data/auth_repository.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/profile/presentation/profile_screen.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';

import '../../../helpers/fake_auth.dart';
import '../../../helpers/fakes.dart';

void main() {
  late FakeProfileRepository profiles;
  late FakeAuthRepository auth;
  late Prefs prefs;
  late FakeGameRepository game;

  Future<Navigations> pump(WidgetTester tester, {int xp = 340}) async {
    game = FakeGameRepository()
      ..playerInfo = PlayerInfo(xpTotal: xp, xpWeek: 0, achievements: {});
    profiles = FakeProfileRepository();
    auth = FakeAuthRepository();
    prefs = await fakePrefs();
    return await pumpRouted(
      tester,
      const ProfileScreen(),
      overrides: [
        profileRepositoryProvider.overrideWithValue(profiles),
        authRepositoryProvider.overrideWithValue(auth),
        prefsProvider.overrideWithValue(prefs),
        gameRepositoryProvider.overrideWithValue(game),
        progressRepositoryProvider.overrideWithValue(
          FakeProgressRepository([
            level('A1', seen: 20, learned: 12, mastered: 4),
            level('A2', learned: 3),
          ]),
        ),
      ],
    );
  }

  testWidgets('muestra nick, nivel actual y cifras', (tester) async {
    await pump(tester);
    expect(find.text('@marinera'), findsOneWidget);
    expect(find.text('aprendiendo inglés A2'), findsOneWidget);
    expect(find.text('15'), findsOneWidget); // aprendidas
    expect(find.text('4'), findsOneWidget); // dominadas
  });

  testWidgets('borrar cuenta exige escribir el nick exacto', (tester) async {
    final nav = await pump(tester);
    await tester.ensureVisible(find.text('Borrar cuenta'));
    await tester.tap(find.text('Borrar cuenta'));
    await tester.pumpAndSettle();
    final confirm = find.widgetWithText(FilledButton, 'Borrar');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('delete-confirm')), 'Marinera');
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('delete-confirm')), 'marinera');
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(profiles.calls, contains('delete'));
    expect(nav.pushed.single.$1, '/login');
  });

  testWidgets('tema y cerrar sesión', (tester) async {
    await pump(tester);
    await tester.ensureVisible(find.text('Oscuro'));
    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();
    expect(prefs.themeMode, ThemeMode.dark);
    await tester.ensureVisible(find.text('Cerrar sesión'));
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(auth.calls, ['signOut']);
  });

  testWidgets('cambiar el nick con el lápiz', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Cambiar nick'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('nickname-field')), 'grumete');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(profiles.calls.last, 'identity:grumete:boat:orange');
    expect(find.text('@grumete'), findsOneWidget);
  });

  group('capa de juego', () {
    Future<void> openVehicles(WidgetTester tester) async {
      await tester.tap(find.text('Cambiar vehículo'));
      await tester.pumpAndSettle();
    }

    testWidgets('nivel y XP', (tester) async {
      await pump(tester);
      expect(find.text('Nivel 3 · 340 XP'), findsOneWidget);
    });

    testWidgets('con nivel 10 el tren se puede elegir', (tester) async {
      await pump(tester, xp: 4475);
      await openVehicles(tester);
      await tester.tap(find.byKey(const Key('vehicle-train')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(profiles.calls.last, 'identity:marinera:train:orange');
    });

    testWidgets('con nivel 9 el tren sigue bloqueado', (tester) async {
      await pump(tester, xp: 4000);
      await openVehicles(tester);
      expect(find.text('Nv 10'), findsOneWidget);
      await tester.tap(find.byKey(const Key('vehicle-train')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(profiles.calls.last, 'identity:marinera:boat:orange');
    });

    testWidgets('si el servidor lo rechaza, avisa', (tester) async {
      await pump(tester);
      profiles.saveResult = NicknameStatus.locked;
      await openVehicles(tester);
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Aún no lo has desbloqueado'), findsOneWidget);
    });

    testWidgets('«Sonidos» se puede apagar', (tester) async {
      await pump(tester);
      await tester.scrollUntilVisible(find.text('Sonidos'), 200);
      await tester.tap(find.text('Sonidos'));
      await tester.pumpAndSettle();
      expect(prefs.soundOn, isFalse);
    });

    testWidgets('«Ocultarme del ranking»', (tester) async {
      await pump(tester);
      await tester.scrollUntilVisible(find.text('Ocultarme del ranking'), 200);
      await tester.tap(find.text('Ocultarme del ranking'));
      await tester.pumpAndSettle();
      expect(game.hiddenCalls, [true]);
    });
  });

  testWidgets('«Pasaporte de logros» abre el pasaporte', (tester) async {
    final nav = await pump(tester);
    await tester.scrollUntilVisible(find.text('Pasaporte de logros'), 200);
    await tester.tap(find.text('Pasaporte de logros'));
    await tester.pumpAndSettle();
    expect(nav.pushed.single.$1, '/passport');
  });

  testWidgets('«Créditos» cita las fuentes del vocabulario', (tester) async {
    await pump(tester);
    await tester.scrollUntilVisible(find.text('Créditos'), 200);
    await tester.tap(find.text('Créditos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('CEFR-J Wordlist'), findsOneWidget);
    expect(find.textContaining('Tokyo University'), findsOneWidget);
    expect(find.textContaining('Carnegie Mellon University'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Licencias del software'), 200);
    await tester.tap(find.text('Licencias del software'));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
  });
}
