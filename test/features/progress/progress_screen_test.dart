import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/map/data/map_repository.dart';
import 'package:galdi/features/progress/presentation/progress_screen.dart';

import '../../helpers/fakes.dart';

void main() {
  testWidgets('una barra por mar y los días practicados marcados', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final repo =
        FakeMapRepository([
            island(id: 1, learned: 5),
            island(id: 2, cefr: 'A2', total: 10, learned: 10),
          ])
          ..days = [today, DateTime(now.year, now.month - 1, 15)]
          ..streakInfo = const StreakInfo(current: 7, practicedToday: true);
    await pumpRouted(
      tester,
      const ProgressScreen(),
      overrides: [mapRepositoryProvider.overrideWithValue(repo)],
    );
    expect(find.text('Palabras aprendidas'), findsOneWidget);
    expect(find.byKey(const Key('sea-bar-A1')), findsOneWidget);
    expect(find.byKey(const Key('sea-bar-A2')), findsOneWidget);
    expect(find.text('5 / 20'), findsOneWidget);
    expect(find.text('10 / 10'), findsOneWidget);
    expect(find.text('🔥 7 días'), findsOneWidget);
    expect(find.byKey(Key('practiced-${today.day}')), findsOneWidget);
    expect(find.byKey(const Key('practiced-15')), findsNothing);

    await tester.ensureVisible(find.byTooltip('Mes anterior'));
    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('practiced-15')), findsOneWidget);
  });
}
