import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/onboarding/presentation/onboarding_flow.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';
import 'package:galdi/features/session/data/speech_input.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakeProfileRepository profiles;
  late FakeSpeechInput speech;
  late Prefs prefs;

  setUp(() {
    profiles = FakeProfileRepository()
      ..profile = const Profile(
        nickname: null,
        vehicle: Vehicle.boat,
        color: VehicleColor.orange,
        startLevel: null,
      );
    speech = FakeSpeechInput();
  });

  Future<Navigations> pump(WidgetTester tester) async {
    prefs = await fakePrefs();
    return await pumpRouted(
      tester,
      const OnboardingFlow(),
      overrides: [
        profileRepositoryProvider.overrideWithValue(profiles),
        speechInputProvider.overrideWithValue(speech),
        prefsProvider.overrideWithValue(prefs),
      ],
    );
  }

  Finder nextButton() => find.widgetWithText(FilledButton, 'Siguiente');

  Future<void> typeNick(WidgetTester tester, String nick) async {
    await tester.enterText(find.byKey(const Key('nickname-field')), nick);
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
  }

  Future<void> tapNext(WidgetTester tester) async {
    await tester.ensureVisible(nextButton());
    await tester.tap(nextButton());
    await tester.pumpAndSettle();
  }

  testWidgets('nick inválido: motivo y «Siguiente» desactivado', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Antes de zarpar · 1 de 4'), findsOneWidget);
    await typeNick(tester, 'ab');
    expect(find.text('Mínimo 3 caracteres'), findsOneWidget);
    expect(tester.widget<FilledButton>(nextButton()).onPressed, isNull);
    await typeNick(tester, 'hola mundo');
    expect(find.text('Solo letras, números y _'), findsOneWidget);
    await typeNick(tester, 'admin');
    expect(find.text('no permitido'), findsOneWidget);
    expect(profiles.calls.where((c) => c.startsWith('check')), isEmpty);
  });

  testWidgets('nick válido: comprueba en remoto tras 400 ms', (tester) async {
    await pump(tester);
    await typeNick(tester, 'marinera');
    expect(profiles.calls, ['check:marinera']);
    expect(find.text('✓ libre'), findsOneWidget);
    expect(tester.widget<FilledButton>(nextButton()).onPressed, isNotNull);
  });

  testWidgets('ocupado al guardar aunque antes estuviera libre', (
    tester,
  ) async {
    profiles.saveResult = NicknameStatus.taken;
    await pump(tester);
    await typeNick(tester, 'marinera');
    await tapNext(tester);
    expect(find.text('ocupado'), findsOneWidget);
    expect(find.text('Antes de zarpar · 1 de 4'), findsOneWidget);
  });

  testWidgets('los vehículos bloqueados no se pueden elegir', (tester) async {
    await pump(tester);
    await typeNick(tester, 'marinera');
    await tester.tap(find.byKey(const Key('vehicle-submarine')));
    await tester.tap(find.byKey(const Key('vehicle-plane')));
    await tester.tap(find.byKey(const Key('color-pink')));
    await tester.pumpAndSettle();
    expect(find.text('logro'), findsWidgets);
    await tapNext(tester);
    expect(profiles.calls.last, 'identity:marinera:plane:pink');
  });

  testWidgets('recorrido: nivel, micro no disponible → texto, tutorial', (
    tester,
  ) async {
    speech.isAvailable = false;
    final nav = await pump(tester);
    await typeNick(tester, 'marinera');
    await tapNext(tester);
    expect(find.text('Antes de zarpar · 2 de 4'), findsOneWidget);
    await tester.tap(find.text('A2'));
    await tester.pumpAndSettle();
    await tapNext(tester);
    expect(profiles.calls.last, 'level:A2');
    expect(find.text('Antes de zarpar · 3 de 4'), findsOneWidget);
    expect(
      find.text(
        'Tu navegador no permite usar el micrófono: responderás escribiendo.',
      ),
      findsOneWidget,
    );
    expect(prefs.lastMode, AnswerMode.text);
    await tapNext(tester);
    expect(find.text('Antes de zarpar · 4 de 4'), findsOneWidget);
    await tester.tap(find.text('Saltar'));
    await tester.pumpAndSettle();
    expect(nav.pushed.single.$1, '/practice');
  });

  testWidgets('micro: prueba «hello» y se puede seguir aunque falle', (
    tester,
  ) async {
    speech.results.add(const SpeechHeard(['yellow']));
    await pump(tester);
    await typeNick(tester, 'marinera');
    await tapNext(tester);
    await tester.tap(find.text('A1'));
    await tester.pumpAndSettle();
    await tapNext(tester);
    await tester.tap(find.text('Probar: di «hello»'));
    await tester.pumpAndSettle();
    expect(find.text('He oído «yellow»'), findsOneWidget);
    expect(prefs.lastMode, AnswerMode.voice);
    await tapNext(tester);
    expect(find.text('Antes de zarpar · 4 de 4'), findsOneWidget);
  });

  testWidgets('los colores especiales tampoco se pueden elegir', (
    tester,
  ) async {
    await pump(tester);
    await typeNick(tester, 'marinera');
    await tester.tap(find.byKey(const Key('color-gold')));
    await tester.pumpAndSettle();
    await tapNext(tester);
    expect(profiles.calls.last, 'identity:marinera:boat:orange');
  });
}
