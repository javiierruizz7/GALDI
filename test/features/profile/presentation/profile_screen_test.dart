import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/auth/data/auth_repository.dart';
import 'package:galdi/features/map/data/map_repository.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/profile/presentation/profile_screen.dart';

import '../../../helpers/fake_auth.dart';
import '../../../helpers/fakes.dart';

void main() {
  late FakeProfileRepository profiles;
  late FakeAuthRepository auth;
  late Prefs prefs;

  Future<Navigations> pump(WidgetTester tester) async {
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
        mapRepositoryProvider.overrideWithValue(
          FakeMapRepository([
            island(id: 1, learned: 12, mastered: 4),
            island(id: 2, cefr: 'A2', next: true, learned: 3),
          ]),
        ),
      ],
    );
  }

  testWidgets('muestra nick, mar actual y cifras', (tester) async {
    await pump(tester);
    expect(find.text('@marinera'), findsOneWidget);
    expect(find.text('navegando en A2'), findsOneWidget);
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
}
