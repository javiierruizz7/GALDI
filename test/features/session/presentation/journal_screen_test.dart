import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/game/data/game_sounds.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';
import 'package:galdi/features/session/data/session_repository.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:galdi/features/session/domain/session_summary.dart';
import 'package:galdi/features/session/presentation/journal_screen.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakeSessionRepository repo;
  late FakeProgressRepository progress;
  late FakeGameRepository game;
  late FakeSoundPlayer sounds;

  setUp(() {
    game = FakeGameRepository();
    sounds = FakeSoundPlayer();
    repo = FakeSessionRepository();
    progress = FakeProgressRepository()
      ..streakInfo = const StreakInfo(current: 3, practicedToday: false);
    repo.onFinish = () => progress.streakInfo = const StreakInfo(
      current: 4,
      practicedToday: true,
    );
  });

  FinishedSession done({
    int failed = 1,
    int xp = 0,
    int bestCombo = 0,
    List<SessionCard> gold = const [],
  }) => FinishedSession(
    sessionId: 'sesion-9',
    mode: AnswerMode.voice,
    summary: SessionSummary(
      cards: 4 + failed,
      firstTryCorrect: 3,
      recovered: 1,
      failed: failed,
      duration: const Duration(minutes: 2, seconds: 5),
      failedCards: [
        for (var i = 0; i < failed; i++)
          card(10 + i, prompt: 'el banco', accepted: ['bank']),
      ],
      stamped: [
        card(1, prompt: 'la madre'),
        card(2, prompt: 'el padre'),
        card(3, prompt: 'la hija'),
        card(4, prompt: 'el hijo'),
      ],
      xp: xp,
      bestCombo: bestCombo,
      goldStamps: gold,
    ),
  );

  Future<Navigations> pump(WidgetTester tester, FinishedSession d) async =>
      await pumpRouted(
        tester,
        JournalScreen(done: d),
        overrides: [
          sessionRepositoryProvider.overrideWithValue(repo),
          progressRepositoryProvider.overrideWithValue(progress),
          gameRepositoryProvider.overrideWithValue(game),
          soundPlayerProvider.overrideWithValue(sounds),
          prefsProvider.overrideWithValue(await fakePrefs()),
        ],
      );

  testWidgets('cifras, tiempo y postales del día', (tester) async {
    await pump(tester, done());
    expect(find.text('Diario de viaje'), findsOneWidget);
    expect(find.text('Aciertos a la primera'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Recuperadas'), findsOneWidget);
    expect(find.text('Falladas'), findsOneWidget);
    expect(find.text('2 min 05 s'), findsOneWidget);
    expect(find.text('la madre'), findsOneWidget);
    expect(find.text('el banco'), findsOneWidget);
    expect(find.byKey(const Key('stamp-1')), findsOneWidget);
    expect(find.byKey(const Key('stamp-10')), findsNothing);
  });

  testWidgets('racha actualizada tras terminar y día sumado', (tester) async {
    await pump(tester, done());
    expect(find.text('🔥 4 días'), findsOneWidget);
    expect(find.text('¡Día sumado a tu racha!'), findsOneWidget);
  });

  testWidgets('si ya se practicó hoy no dice «día sumado»', (tester) async {
    progress.streakInfo = const StreakInfo(current: 4, practicedToday: true);
    await pump(tester, done());
    expect(find.text('🔥 4 días'), findsOneWidget);
    expect(find.text('¡Día sumado a tu racha!'), findsNothing);
  });

  testWidgets('finish se llama una sola vez aunque se reconstruya', (
    tester,
  ) async {
    await pump(tester, done());
    tester.view.physicalSize =
        const Size(500, 1000) * tester.view.devicePixelRatio;
    await tester.pumpAndSettle();
    expect(repo.finishCalls, 1);
    expect(repo.calls, ['finish:sesion-9']);
    expect(repo.finished!.cards, 5);
  });

  testWidgets('si finish falla se reintenta; si sigue, avisa sin bloquear', (
    tester,
  ) async {
    repo.finishFailures = 2;
    await pump(tester, done());
    expect(repo.finishCalls, 2);
    expect(
      find.text('No se ha podido guardar el final de la sesión'),
      findsOneWidget,
    );
    expect(find.text('Volver a las tarjetas'), findsOneWidget);
  });

  testWidgets('«Repasar las falladas» abre una sesión con ellas', (
    tester,
  ) async {
    final nav = await pump(tester, done());
    await tester.ensureVisible(find.text('Repasar las falladas'));
    await tester.tap(find.text('Repasar las falladas'));
    await tester.pumpAndSettle();
    final (path, extra) = nav.pushed.single;
    expect(path, '/session');
    final r = extra! as RetryRequest;
    expect(r.cards.single.conceptId, 10);
    expect(r.mode, AnswerMode.voice);
    expect(r.kind, 'retry');
  });

  testWidgets('sin falladas no hay botón de repasarlas', (tester) async {
    final nav = await pump(tester, done(failed: 0));
    expect(find.text('Repasar las falladas'), findsNothing);
    await tester.ensureVisible(find.text('Volver a las tarjetas'));
    await tester.tap(find.text('Volver a las tarjetas'));
    await tester.pumpAndSettle();
    expect(nav.pushed.single.$1, '/practice');
  });

  group('capa de juego', () {
    testWidgets('XP ganados y mejor combo', (tester) async {
      await pump(tester, done(xp: 140, bestCombo: 7));
      expect(find.text('XP ganados'), findsOneWidget);
      expect(find.text('+140'), findsOneWidget);
      expect(find.text('Mejor combo'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('logro nuevo → sello en el pasaporte', (tester) async {
      repo.newAchievements = ['combo_10'];
      await pump(tester, done());
      expect(find.text('¡Nuevo sello en tu pasaporte!'), findsOneWidget);
      expect(find.text('Racha de aciertos'), findsOneWidget);
    });

    testWidgets('subida de nivel: aviso y sonido', (tester) async {
      game.playerInfo = const PlayerInfo(
        xpTotal: 90,
        xpWeek: 90,
        achievements: {},
      );
      repo.onFinish = () => game.playerInfo = const PlayerInfo(
        xpTotal: 140,
        xpWeek: 140,
        achievements: {},
      );
      await pump(tester, done(xp: 50));
      expect(find.text('¡Nivel 2!'), findsOneWidget);
      expect(sounds.played, ['sounds/level_up.wav']);
      expect(repo.finishCalls, 1);
    });

    testWidgets('sin logros ni subida no dice nada de eso', (tester) async {
      await pump(tester, done(xp: 20));
      expect(find.text('¡Nuevo sello en tu pasaporte!'), findsNothing);
      expect(find.textContaining('¡Nivel'), findsNothing);
      expect(sounds.played, isEmpty);
      expect(find.text('Nuevos sellos de oro'), findsNothing);
    });

    testWidgets('palabras dominadas → sellos de oro', (tester) async {
      await pump(tester, done(gold: [card(1, prompt: 'la madre')]));
      expect(find.text('Nuevos sellos de oro'), findsOneWidget);
      expect(find.byKey(const Key('gold-1')), findsOneWidget);
    });
  });
}
