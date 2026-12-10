import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/map/data/map_repository.dart';
import 'package:galdi/features/session/data/session_repository.dart';
import 'package:galdi/features/session/domain/session_card.dart';
import 'package:galdi/features/session/domain/session_summary.dart';
import 'package:galdi/features/session/presentation/journal_screen.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakeSessionRepository repo;
  late FakeMapRepository map;

  setUp(() {
    repo = FakeSessionRepository();
    map = FakeMapRepository()
      ..streakInfo = const StreakInfo(current: 3, practicedToday: false);
    repo.onFinish = () =>
        map.streakInfo = const StreakInfo(current: 4, practicedToday: true);
  });

  FinishedSession done({int failed = 1}) => FinishedSession(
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
    ),
  );

  Future<Navigations> pump(WidgetTester tester, FinishedSession d) async =>
      await pumpRouted(
        tester,
        JournalScreen(done: d),
        overrides: [
          sessionRepositoryProvider.overrideWithValue(repo),
          mapRepositoryProvider.overrideWithValue(map),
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
    map.streakInfo = const StreakInfo(current: 4, practicedToday: true);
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
    expect(find.text('Volver al mapa'), findsOneWidget);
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
    await tester.ensureVisible(find.text('Volver al mapa'));
    await tester.tap(find.text('Volver al mapa'));
    await tester.pumpAndSettle();
    expect(nav.pushed.single.$1, '/map');
  });
}
