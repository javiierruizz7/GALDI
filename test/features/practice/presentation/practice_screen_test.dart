import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/practice/data/practice_repository.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/practice/presentation/practice_screen.dart';
import 'package:galdi/features/session/domain/session_card.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakePracticeRepository repo;

  VocabEntry word(int id) => VocabEntry(
    conceptId: id,
    prompt: 'palabra $id',
    answer: 'word$id',
    cefr: 'A1',
    pos: 'noun',
    status: WordStatus.isNew,
  );

  setUp(() {
    repo = FakePracticeRepository()
      ..options = const [
        FilterOption(
          kind: FilterKind.level,
          value: 'A1',
          label: 'A1',
          words: 60,
        ),
        FilterOption(
          kind: FilterKind.level,
          value: 'A2',
          label: 'A2',
          words: 40,
        ),
        FilterOption(
          kind: FilterKind.topic,
          value: 'home',
          label: 'Casa',
          words: 12,
        ),
        FilterOption(
          kind: FilterKind.pos,
          value: 'noun',
          label: 'noun',
          words: 90,
        ),
        FilterOption(
          kind: FilterKind.pos,
          value: 'phrase',
          label: 'phrase',
          words: 10,
        ),
      ]
      ..words = [for (var i = 1; i <= 12; i++) word(i)];
  });

  Future<Navigations> pump(WidgetTester tester) async => await pumpRouted(
    tester,
    const PracticeScreen(),
    size: const Size(420, 1400),
    overrides: [
      practiceRepositoryProvider.overrideWithValue(repo),
      prefsProvider.overrideWithValue(
        await fakePrefs({
          'flutter.last_mode': 'text',
          'flutter.last_count': 10,
        }),
      ),
    ],
  );

  testWidgets('«General» practica todo el vocabulario', (tester) async {
    final nav = await pump(tester);
    expect(find.text('Todo el vocabulario · 100 palabras'), findsOneWidget);
    await tester.tap(find.text('Practicar todo'));
    await tester.pumpAndSettle();
    final (path, extra) = nav.pushed.single;
    expect(path, '/session');
    final r = extra! as PracticeRequest;
    expect(r.filter.isEmpty, isTrue);
    expect(r.count, 10);
    expect(r.mode, AnswerMode.text);
  });

  testWidgets('con un tema, practica ese tema', (tester) async {
    final nav = await pump(tester);
    await tester.tap(find.text('Casa (12)'));
    await tester.pumpAndSettle();
    expect(find.text('12 palabras con estos filtros'), findsOneWidget);
    await tester.tap(find.text('Practicar 10'));
    await tester.pumpAndSettle();
    final r = nav.pushed.single.$2! as PracticeRequest;
    expect(r.filter, const PracticeFilter(topics: {'home'}));
  });

  testWidgets('filtro sin palabras: aviso y botón desactivado', (tester) async {
    repo.words = [];
    final nav = await pump(tester);
    await tester.tap(find.text('A2 (40)'));
    await tester.pumpAndSettle();
    expect(find.text('No hay palabras con estos filtros'), findsOneWidget);
    await tester.tap(find.text('Practicar 10'));
    await tester.pumpAndSettle();
    expect(nav.pushed, isEmpty);
  });

  testWidgets('tipos con nombre en español; «phrase» son expresiones', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Sustantivos (90)'), findsOneWidget);
    expect(find.text('Expresiones e idioms (10)'), findsOneWidget);
  });
}
