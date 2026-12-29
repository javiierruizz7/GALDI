import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/flashcards/domain/word_register.dart';
import 'package:galdi/features/game/data/game_sounds.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';
import 'package:galdi/features/session/data/session_repository.dart';
import 'package:galdi/features/session/data/speaker.dart';
import 'package:galdi/features/session/data/speech_input.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:galdi/features/session/domain/session_summary.dart';
import 'package:galdi/features/session/presentation/session_screen.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakeSessionRepository repo;
  late FakeSpeechInput speech;
  late FakeSpeaker speaker;
  late FakeSoundPlayer sounds;

  setUp(() {
    repo = FakeSessionRepository(
      cards: [
        card(1, prompt: 'la manzana', accepted: ['apple']),
        for (var i = 2; i <= 5; i++) card(i, prompt: 'palabra $i'),
      ],
    );
    speech = FakeSpeechInput();
    speaker = FakeSpeaker();
    sounds = FakeSoundPlayer();
  });

  Future<Navigations> pump(
    WidgetTester tester, {
    AnswerMode mode = AnswerMode.text,
    bool soundOn = true,
    SessionRequest? request,
  }) async => await pumpRouted(
    tester,
    SessionScreen(request: request ?? ReviewRequest(count: 20, mode: mode)),
    overrides: [
      sessionRepositoryProvider.overrideWithValue(repo),
      speechInputProvider.overrideWithValue(speech),
      speakerProvider.overrideWithValue(speaker),
      progressRepositoryProvider.overrideWithValue(FakeProgressRepository()),
      prefsProvider.overrideWithValue(
        await fakePrefs({'flutter.sound_on': soundOn}),
      ),
      soundPlayerProvider.overrideWithValue(sounds),
    ],
  );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('answer-field')), text);
    await tester.tap(find.text('Comprobar'));
    await tester.pumpAndSettle();
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
  }

  testWidgets('al salir a medias se vuelve a pedir el progreso', (
    tester,
  ) async {
    final nav = await pump(tester);
    final scope = ProviderScope.containerOf(
      tester.element(find.byType(SessionScreen)),
    )..listen(sectionsProvider, (_, _) {});
    final progress =
        scope.read(progressRepositoryProvider) as FakeProgressRepository;
    await tester.pumpAndSettle();
    expect(progress.loads, 1);
    await tester.tap(find.byTooltip('Salir'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Salir'));
    await tester.pumpAndSettle();
    expect(nav.pushed.single.$1, '/practice');
    expect(progress.loads, 2);
  });

  testWidgets('empieza la sesión y muestra la postal con el contador', (
    tester,
  ) async {
    await pump(tester);
    expect(repo.calls.first, 'review:20');
    expect(repo.calls, contains('start:review'));
    expect(find.text('la manzana'), findsOneWidget);
    expect(find.text('Dilo en inglés'), findsOneWidget);
    expect(find.text('0 / 5'), findsOneWidget);
  });

  testWidgets('acierto por texto: sello y pronuncia la palabra', (
    tester,
  ) async {
    await pump(tester);
    await type(tester, 'apple');
    expect(find.text('¡BIEN!'), findsOneWidget);
    expect(speaker.spoken, ['apple']);
    expect(find.text('/wɜːd/'), findsOneWidget);
    expect(find.text('A sentence.'), findsOneWidget);
    expect(find.text('Siguiente'), findsOneWidget);
  });

  testWidgets('conjunción: registro de la respuesta y de las que difieren', (
    tester,
  ) async {
    repo.cards = [
      card(
        1,
        prompt: 'hasta que',
        accepted: ['until', 'up until', 'till'],
        registers: [
          WordRegister.neutral,
          WordRegister.neutral,
          WordRegister.informal,
        ],
      ),
    ];
    await pump(tester);
    expect(find.textContaining('Registro'), findsNothing);
    await type(tester, 'until');
    expect(find.text('Registro: indiferente'), findsOneWidget);
    expect(find.text('También: up until, till (informal)'), findsOneWidget);
  });

  testWidgets('sin registro no se menciona', (tester) async {
    await pump(tester);
    await type(tester, 'apple');
    expect(find.textContaining('Registro'), findsNothing);
  });

  testWidgets('fallo por voz: «Has dicho» y «Me ha entendido mal»', (
    tester,
  ) async {
    speech.results.add(const SpeechHeard(['bank']));
    await pump(tester, mode: AnswerMode.voice);
    await tester.tap(find.text('Pulsa y habla'));
    await tester.pumpAndSettle();
    expect(find.text('Has dicho “bank”'), findsOneWidget);
    expect(find.text('apple'), findsOneWidget);
    await tester.tap(find.text('Me ha entendido mal (era correcto)'));
    await tester.pumpAndSettle();
    await next(tester);
    expect(repo.records.single.correct, isTrue);
  });

  testWidgets('sin oír nada: aviso y no avanza ni registra', (tester) async {
    speech.results.add(const SpeechSilence());
    await pump(tester, mode: AnswerMode.voice);
    await tester.tap(find.text('Pulsa y habla'));
    await tester.pumpAndSettle();
    expect(find.text('No te he oído, prueba otra vez'), findsOneWidget);
    expect(find.text('Siguiente'), findsNothing);
    expect(find.text('la manzana'), findsOneWidget);
    expect(repo.records, isEmpty);
  });

  testWidgets('voz no disponible: campo de texto y aviso', (tester) async {
    speech.isAvailable = false;
    await pump(tester, mode: AnswerMode.voice);
    expect(find.byKey(const Key('answer-field')), findsOneWidget);
    expect(find.text('Pulsa y habla'), findsNothing);
    expect(
      find.text('Tu navegador no permite hablar: responde escribiendo'),
      findsOneWidget,
    );
  });

  testWidgets('«Escribir» cambia de voz a texto', (tester) async {
    await pump(tester, mode: AnswerMode.voice);
    await tester.tap(find.text('Escribir'));
    await tester.pumpAndSettle();
    await type(tester, 'apple');
    expect(find.text('¡BIEN!'), findsOneWidget);
  });

  testWidgets('«No lo sé» revela la respuesta', (tester) async {
    await pump(tester);
    await tester.tap(find.text('No lo sé'));
    await tester.pumpAndSettle();
    expect(find.text('No pasa nada'), findsOneWidget);
    expect(find.text('apple'), findsOneWidget);
    expect(speaker.spoken, ['apple']);
  });

  testWidgets('la fallada vuelve 3 tarjetas después', (tester) async {
    await pump(tester);
    await tester.tap(find.text('No lo sé'));
    await tester.pumpAndSettle();
    await next(tester);
    for (var i = 2; i <= 4; i++) {
      expect(find.text('palabra $i'), findsOneWidget);
      await type(tester, 'word$i');
      await next(tester);
    }
    expect(find.text('la manzana'), findsOneWidget);
    expect(find.text('Segunda oportunidad'), findsOneWidget);
  });

  testWidgets('✕ pide confirmación antes de salir', (tester) async {
    await pump(tester);
    await tester.tap(find.byTooltip('Salir'));
    await tester.pumpAndSettle();
    expect(find.text('¿Salir? Lo respondido se guarda'), findsOneWidget);
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    expect(find.text('la manzana'), findsOneWidget);
  });

  testWidgets('sin red al guardar: aviso y reintento', (tester) async {
    await pump(tester);
    await type(tester, 'apple');
    repo.failRecords = 2;
    await next(tester);
    expect(find.text('Sin conexión, reintentar'), findsOneWidget);
    expect(find.text('la manzana'), findsOneWidget);
    await tester.tap(find.text('Sin conexión, reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('palabra 2'), findsOneWidget);
  });

  testWidgets('al terminar va al diario con el resumen', (tester) async {
    repo.cards = [
      card(1, prompt: 'la manzana', accepted: ['apple']),
    ];
    final nav = await pump(tester);
    await type(tester, 'apple');
    await next(tester);
    final (path, extra) = nav.pushed.single;
    expect(path, '/journal');
    final done = extra! as FinishedSession;
    expect(done.summary.firstTryCorrect, 1);
    expect(done.mode, AnswerMode.text);
    expect(done.sessionId, repo.records.single.sessionId);
  });

  testWidgets('sesión vacía: «Nada que repasar ahora»', (tester) async {
    repo.cards = [];
    final nav = await pump(tester);
    expect(find.text('Nada que repasar ahora'), findsOneWidget);
    expect(repo.calls.where((c) => c.startsWith('start')), isEmpty);
    await tester.tap(find.text('Volver a las tarjetas'));
    await tester.pumpAndSettle();
    expect(nav.pushed.single.$1, '/practice');
  });

  testWidgets('salir mientras escucha apaga el micrófono', (tester) async {
    speech.gate = Completer<SpeechResult>();
    await pump(tester, mode: AnswerMode.voice);
    await tester.tap(find.text('Pulsa y habla'));
    await tester.pump();
    expect(find.text('Escuchando…'), findsOneWidget);
    await tester.tap(find.byTooltip('Salir'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Salir'));
    await tester.pumpAndSettle();
    expect(speech.stops, 1);
    speech.gate!.complete(const SpeechSilence());
    await tester.pumpAndSettle();
  });

  group('capa de juego', () {
    setUp(() {
      repo.cards = [
        for (var i = 1; i <= 6; i++) card(i, prompt: 'palabra $i', kind: 'due'),
      ];
    });

    testWidgets('acierto: suena y suma XP al confirmar', (tester) async {
      await pump(tester);
      expect(find.text('· 0 XP'), findsOneWidget);
      await type(tester, 'word1');
      expect(sounds.played, ['sounds/correct.wav']);
      await tester.tap(find.text('Siguiente'));
      await tester.pump();
      expect(find.text('+10 XP'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('· 10 XP'), findsOneWidget);
    });

    testWidgets('fallo: suena el sonido de fallo', (tester) async {
      await pump(tester);
      await type(tester, 'nope');
      expect(sounds.played, ['sounds/wrong.wav']);
    });

    testWidgets('cinco aciertos seguidos → combo x5', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('combo')), findsNothing);
      for (var i = 1; i <= 5; i++) {
        await type(tester, 'word$i');
        await next(tester);
      }
      expect(find.text('🔥 x5'), findsOneWidget);
      expect(find.text('· 60 XP'), findsOneWidget);
    });

    testWidgets('con los sonidos apagados no suena nada', (tester) async {
      await pump(tester, soundOn: false);
      await type(tester, 'word1');
      expect(sounds.played, isEmpty);
    });
  });

  testWidgets('práctica libre: pide sus tarjetas y empieza «practice»', (
    tester,
  ) async {
    await pump(
      tester,
      request: const PracticeRequest(
        count: 10,
        mode: AnswerMode.text,
        filter: PracticeFilter(levels: {'A1'}, topics: {'home'}),
      ),
    );
    expect(repo.calls.first, 'practice:10:A1:home:');
    expect(repo.calls, contains('start:practice'));
    expect(find.text('la manzana'), findsOneWidget);
  });
}
