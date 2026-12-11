import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/game/presentation/passport_screen.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakeGameRepository game;

  setUp(() => game = FakeGameRepository());

  Future<void> pump(WidgetTester tester) async {
    await pumpRouted(
      tester,
      const PassportScreen(),
      size: const Size(500, 4000),
      overrides: [gameRepositoryProvider.overrideWithValue(game)],
    );
  }

  testWidgets('sellos conseguidos en color y pendientes en gris', (
    tester,
  ) async {
    game.playerInfo = const PlayerInfo(
      xpTotal: 10,
      xpWeek: 10,
      achievements: {'streak_3', 'combo_10'},
    );
    await pump(tester);
    expect(find.byKey(const Key('stamp-streak_3')), findsOneWidget);
    expect(find.byKey(const Key('stamp-combo_10')), findsOneWidget);
    expect(find.byKey(const Key('pending-streak_7')), findsOneWidget);
    expect(find.byWidgetPredicate(_pending), findsNWidgets(16));
    expect(find.text('2 de 18 sellos'), findsOneWidget);
  });

  testWidgets('sellos de oro con sus palabras', (tester) async {
    game.stamps = const [
      GoldStamp(conceptId: 1, prompt: 'la madre', answer: 'mother'),
      GoldStamp(conceptId: 2, prompt: 'el padre', answer: 'father'),
    ];
    await pump(tester);
    expect(find.text('2 sellos de oro'), findsOneWidget);
    expect(find.text('la madre → mother'), findsOneWidget);
    expect(find.text('el padre → father'), findsOneWidget);
  });

  testWidgets('sin sellos de oro lo explica', (tester) async {
    await pump(tester);
    expect(find.text('0 sellos de oro'), findsOneWidget);
    expect(find.textContaining('dominas'), findsOneWidget);
  });
}

bool _pending(Widget w) =>
    w.key is ValueKey<String> &&
    (w.key! as ValueKey<String>).value.startsWith('pending-');
