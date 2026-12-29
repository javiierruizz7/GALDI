import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/game/presentation/ranking_screen.dart';
import 'package:galdi/features/profile/domain/vehicle.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakeGameRepository game;

  setUp(() => game = FakeGameRepository());

  // Jueves 10 de diciembre de 2026.
  Future<void> pump(WidgetTester tester) async => await pumpRouted(
    tester,
    RankingScreen(now: () => DateTime(2026, 12, 10, 12)),
    overrides: [gameRepositoryProvider.overrideWithValue(game)],
  );

  RankingRow row(int rank, String nick, int xp, {bool me = false}) =>
      RankingRow(
        rank: rank,
        nickname: nick,
        vehicle: Vehicle.boat,
        color: VehicleColor.teal,
        xp: xp,
        isMe: me,
      );

  testWidgets('semana, días que quedan y filas en orden', (tester) async {
    game.rows = [row(1, 'ana', 300), row(2, 'yo', 200, me: true)];
    await pump(tester);
    expect(find.text('Semana del 7 al 13 de diciembre'), findsOneWidget);
    expect(find.text('Quedan 4 días'), findsOneWidget);
    expect(find.text('@ana'), findsOneWidget);
    expect(find.text('300 XP'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('@ana')).dy,
      lessThan(tester.getTopLeft(find.text('@yo')).dy),
    );
    expect(find.byKey(const Key('rank-me')), findsOneWidget);
    expect(find.textContaining('Estás oculto'), findsNothing);
  });

  testWidgets('oculto → aviso', (tester) async {
    game.rows = [
      const RankingRow(
        rank: 1,
        nickname: 'yo',
        vehicle: Vehicle.boat,
        color: VehicleColor.teal,
        xp: 50,
        isMe: true,
        hidden: true,
      ),
    ];
    await pump(tester);
    expect(find.text('Estás oculto: los demás no te ven'), findsOneWidget);
  });

  testWidgets('vacío → mensaje', (tester) async {
    await pump(tester);
    expect(find.text('Aún nadie ha navegado esta semana'), findsOneWidget);
  });
}
