import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/map/data/map_repository.dart';
import 'package:galdi/features/map/presentation/map_screen.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/session/domain/session_card.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakeMapRepository repo;
  late Prefs prefs;

  setUp(() {
    repo = FakeMapRepository([
      island(id: 1, topic: 'family', name: 'Familia', seen: 20, learned: 5),
      island(
        id: 2,
        topic: 'family',
        name: 'Familia',
        ord: 2,
        due: 6,
        last: true,
      ),
      island(id: 3, name: 'Comida', next: true),
      island(id: 4, cefr: 'A2', name: 'Comida', total: 10),
    ]);
  });

  Future<Navigations> pump(WidgetTester tester) async {
    prefs = await fakePrefs();
    return await pumpRouted(
      tester,
      const MapScreen(),
      overrides: [
        mapRepositoryProvider.overrideWithValue(repo),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        prefsProvider.overrideWithValue(prefs),
        gameRepositoryProvider.overrideWithValue(
          FakeGameRepository()
            ..playerInfo = const PlayerInfo(
              xpTotal: 340,
              xpWeek: 40,
              achievements: {},
            ),
        ),
      ],
    );
  }

  testWidgets('cabecera de cada mar con sus contadores', (tester) async {
    await pump(tester);
    expect(find.text('Mar A1 · 5 / 60 palabras · 3 islas'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Mar A2 · 0 / 10 palabras · 1 isla'),
      300,
    );
    expect(find.text('Mar A2 · 0 / 10 palabras · 1 isla'), findsOneWidget);
  });

  testWidgets('siguiente destino, repasos pendientes y @nick', (tester) async {
    await pump(tester);
    expect(find.text('Tu siguiente destino'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('@marinera'), findsOneWidget);
    expect(find.text('3'), findsWidgets); // racha
  });

  testWidgets('tocar una isla abre su ficha y «Practicar aquí»', (
    tester,
  ) async {
    final nav = await pump(tester);
    await tester.ensureVisible(find.byKey(const Key('island-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('island-2')));
    await tester.pumpAndSettle();
    expect(find.text('Isla 2 · Familia · Mar A1'), findsOneWidget);
    expect(find.text('6'), findsWidgets);
    await tester.tap(find.text('Practicar aquí'));
    await tester.pumpAndSettle();
    final (path, extra) = nav.pushed.single;
    expect(path, '/session');
    expect(extra, isA<LessonRequest>());
    expect((extra! as LessonRequest).island.lessonId, 2);
  });

  testWidgets('«Practicar» lanza el repaso del día con el siguiente destino', (
    tester,
  ) async {
    final nav = await pump(tester);
    await tester.tap(find.byKey(const Key('practice-button')));
    await tester.pumpAndSettle();
    final r = nav.pushed.single.$2! as ReviewRequest;
    expect(r.count, 20);
    expect(r.mode, AnswerMode.voice);
    expect(r.newLessonId, 3);
    expect(r.isCustom, isFalse);
  });

  testWidgets('la brújula lista los mares', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('compass-button')));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.textContaining('Mar A1')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.textContaining('Mar A2')),
      findsOneWidget,
    );
    expect(find.text('Volver a mi destino'), findsOneWidget);
  });

  testWidgets('error al cargar: «Reintentar» vuelve a pedir el mapa', (
    tester,
  ) async {
    repo.error = Exception('sin red');
    await pump(tester);
    expect(find.text('Reintentar'), findsOneWidget);
    final before = repo.loads;
    repo.error = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(repo.loads, before + 1);
    expect(find.text('Tu siguiente destino'), findsOneWidget);
  });

  testWidgets('sin contenido: «Aún no hay islas»', (tester) async {
    repo.islands = [];
    await pump(tester);
    expect(find.text('Aún no hay islas'), findsOneWidget);
  });

  testWidgets('«Personalizar» guarda nº y modo y lanza un repaso a medida', (
    tester,
  ) async {
    final nav = await pump(tester);
    await tester.tap(find.text('Personalizar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10'));
    await tester.tap(find.widgetWithText(FilterChip, 'Comida'));
    await tester.tap(find.text('Texto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();
    final r = nav.pushed.single.$2! as ReviewRequest;
    expect(r.count, 10);
    expect(r.mode, AnswerMode.text);
    expect(r.topics, ['food']);
    expect(r.kind, 'custom');
    // Con filtros, las nuevas salen de los filtros, no de la isla sugerida
    // (que puede ser de otro tema y dejaría la sesión sin palabras nuevas).
    expect(r.newLessonId, isNull);
    expect(prefs.lastCount, 10);
    expect(prefs.lastMode, AnswerMode.text);
  });

  testWidgets('la barra superior muestra el nivel', (tester) async {
    await pump(tester);
    expect(find.text('Nv 3'), findsOneWidget);
  });
}
