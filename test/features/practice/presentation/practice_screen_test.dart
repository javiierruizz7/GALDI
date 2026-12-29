import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/prefs.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/flashcards/domain/word_register.dart';
import 'package:galdi/features/game/data/game_repository.dart';
import 'package:galdi/features/practice/data/practice_repository.dart';
import 'package:galdi/features/practice/domain/practice_filter.dart';
import 'package:galdi/features/practice/presentation/practice_screen.dart';
import 'package:galdi/features/profile/data/profile_repository.dart';
import 'package:galdi/features/progress/data/progress_repository.dart';
import 'package:galdi/features/session/data/speaker.dart';
import 'package:galdi/features/session/domain/session_card.dart';

import '../../../helpers/fakes.dart';

void main() {
  late FakePracticeRepository repo;
  late FakeSpeaker speaker;
  late FakeProgressRepository progress;
  late FakeProfileRepository profiles;

  VocabEntry word(int id) => VocabEntry(
    conceptId: id,
    prompt: 'palabra $id',
    answer: 'word$id',
    cefr: 'A1',
    pos: 'noun',
    status: WordStatus.isNew,
  );

  setUp(() {
    speaker = FakeSpeaker();
    profiles = FakeProfileRepository();
    progress = FakeProgressRepository([
      level('A1', seen: 20, learned: 9, due: 4),
      section('food', label: 'Comida', seen: 12, learned: 8, due: 4),
      section('noun', kind: FilterKind.pos, total: 15),
      section('conjunction', kind: FilterKind.pos, total: 6),
      level('A2', total: 30, due: 2),
      section('home', cefr: 'A2', label: 'Casa', total: 10),
      section('food', cefr: 'A2', label: 'Comida', total: 7, learned: 1),
    ]);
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

  Future<Navigations> pump(WidgetTester tester, {String? view}) async {
    final nav = await pumpRouted(
      tester,
      const PracticeScreen(),
      size: const Size(420, 1400),
      overrides: [
        practiceRepositoryProvider.overrideWithValue(repo),
        progressRepositoryProvider.overrideWithValue(progress),
        profileRepositoryProvider.overrideWithValue(profiles),
        gameRepositoryProvider.overrideWithValue(
          FakeGameRepository()
            ..playerInfo = const PlayerInfo(
              xpTotal: 340,
              xpWeek: 40,
              achievements: {},
            ),
        ),
        speakerProvider.overrideWithValue(speaker),
        prefsProvider.overrideWithValue(
          await fakePrefs({
            'flutter.last_mode': 'text',
            'flutter.last_count': 10,
          }),
        ),
      ],
    );
    if (view != null) {
      await tester.tap(find.text(view));
      await tester.pumpAndSettle();
    }
    return nav;
  }

  group('secciones', () {
    testWidgets('barra superior: nick, nivel de juego y racha', (tester) async {
      await pump(tester);
      expect(find.text('@marinera'), findsOneWidget);
      expect(find.text('Nv 3'), findsOneWidget);
      expect(find.byTooltip('Racha'), findsOneWidget);
    });

    testWidgets('abre en el nivel del usuario, con sus temas', (tester) async {
      await pump(tester);
      // A1 ya está visto entero: toca A2.
      expect(find.text('Casa'), findsOneWidget);
      expect(find.text('1 de 7 aprendidas'), findsOneWidget);
      expect(find.text('Sustantivos'), findsNothing);
      await tester.tap(find.byKey(const Key('level-A1')));
      await tester.pumpAndSettle();
      expect(find.text('Casa'), findsNothing);
      expect(find.text('8 de 20 aprendidas'), findsOneWidget);
      expect(find.text('Sustantivos'), findsOneWidget);
    });

    testWidgets('«Todos» suma los niveles de cada tema', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('level-all')));
      await tester.pumpAndSettle();
      expect(find.text('Comida'), findsOneWidget);
      expect(find.text('9 de 27 aprendidas'), findsOneWidget);
    });

    testWidgets('elegir una sección practica ese tema y nivel', (tester) async {
      final nav = await pump(tester);
      await tester.tap(find.byKey(const Key('section-home')));
      await tester.pumpAndSettle();
      expect(find.text('Casa · A2'), findsOneWidget);
      await tester.tap(find.text('30'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Practicar'));
      await tester.pumpAndSettle();
      final (path, extra) = nav.pushed.single;
      expect(path, '/session');
      final r = extra! as PracticeRequest;
      expect(r.filter, const PracticeFilter(levels: {'A2'}, topics: {'home'}));
      expect(r.count, 30);
      expect(r.mode, AnswerMode.text);
      expect(r.section?.label, 'Casa');
    });

    testWidgets('una sección por tipo de palabra', (tester) async {
      final nav = await pump(tester);
      await tester.tap(find.byKey(const Key('level-A1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('section-noun')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Practicar'));
      await tester.pumpAndSettle();
      final r = nav.pushed.single.$2! as PracticeRequest;
      expect(r.filter, const PracticeFilter(levels: {'A1'}, pos: {'noun'}));
    });

    testWidgets('las conjunciones van aparte, antes que los temas', (
      tester,
    ) async {
      final nav = await pump(tester);
      await tester.tap(find.byKey(const Key('level-A1')));
      await tester.pumpAndSettle();
      double y(Finder f) => tester.getTopLeft(f).dy;
      final conjunctions = find.byKey(const Key('section-conjunction'));
      expect(conjunctions, findsOneWidget);
      expect(y(conjunctions), lessThan(y(find.text('Temas de A1'))));
      expect(
        y(find.text('Temas de A1')),
        lessThan(y(find.text('Otros tipos de palabra'))),
      );
      await tester.tap(conjunctions);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Practicar'));
      await tester.pumpAndSettle();
      final r = nav.pushed.single.$2! as PracticeRequest;
      expect(
        r.filter,
        const PracticeFilter(levels: {'A1'}, pos: {'conjunction'}),
      );
    });

    testWidgets('recuerda el nivel elegido, pero no «Todos»', (tester) async {
      await pump(tester);
      expect(find.text('Palabras nuevas desde A2'), findsOneWidget);
      await tester.tap(find.byKey(const Key('level-all')));
      await tester.pumpAndSettle();
      expect(profiles.calls, isEmpty);
      await tester.tap(find.byKey(const Key('level-A2')));
      await tester.pumpAndSettle();
      expect(profiles.calls, ['level:A2']);
    });

    testWidgets('repaso del día con lo pendiente', (tester) async {
      final nav = await pump(tester);
      expect(find.text('6 palabras por repasar'), findsOneWidget);
      await tester.tap(find.text('Empezar'));
      await tester.pumpAndSettle();
      final r = nav.pushed.single.$2! as ReviewRequest;
      expect(r.count, 10);
      expect(r.mode, AnswerMode.text);
    });

    testWidgets('error al cargar: «Reintentar»', (tester) async {
      progress.error = Exception('sin red');
      await pump(tester);
      progress.error = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(progress.loads, 2);
      expect(find.text('Casa'), findsOneWidget);
    });

    testWidgets('sin contenido lo dice', (tester) async {
      progress.rows = [];
      await pump(tester);
      expect(find.text('Aún no hay vocabulario'), findsOneWidget);
    });
  });

  testWidgets('«General» practica todo el vocabulario', (tester) async {
    final nav = await pump(tester, view: 'A medida');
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
    final nav = await pump(tester, view: 'A medida');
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
    final nav = await pump(tester, view: 'A medida');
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
    await pump(tester, view: 'A medida');
    expect(find.text('Sustantivos (90)'), findsOneWidget);
    expect(find.text('Expresiones e idioms (10)'), findsOneWidget);
  });

  group('diccionario', () {
    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.text('Diccionario'));
      await tester.pumpAndSettle();
    }

    testWidgets('lista las palabras con su nivel y estado', (tester) async {
      repo.words = [
        const VocabEntry(
          conceptId: 1,
          prompt: 'la casa',
          answer: 'house',
          cefr: 'A1',
          pos: 'noun',
          status: WordStatus.mastered,
        ),
        word(2),
      ];
      await pump(tester);
      await open(tester);
      expect(repo.searches.last, '@0');
      expect(find.text('la casa'), findsOneWidget);
      expect(find.text('house'), findsOneWidget);
      expect(find.text('Dominada'), findsOneWidget);
      expect(find.text('Nueva'), findsOneWidget);
      expect(find.text('2 palabras'), findsOneWidget);
    });

    testWidgets('buscar espera a que dejes de escribir', (tester) async {
      await pump(tester);
      await open(tester);
      await tester.enterText(find.byKey(const Key('vocab-search')), 'casa');
      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.searches.last, '@0');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(repo.searches.last, 'casa@0');
    });

    testWidgets('la ficha muestra IPA y ejemplo, y pronuncia', (tester) async {
      repo.words = [
        const VocabEntry(
          conceptId: 1,
          prompt: 'la casa',
          answer: 'house',
          cefr: 'A1',
          pos: 'noun',
          status: WordStatus.isNew,
          ipa: '/haʊs/',
          exampleSource: 'Mi casa es azul.',
          exampleTarget: 'My house is blue.',
        ),
      ];
      await pump(tester);
      await open(tester);
      await tester.tap(find.text('la casa'));
      await tester.pumpAndSettle();
      expect(find.text('/haʊs/'), findsOneWidget);
      expect(find.text('My house is blue.'), findsOneWidget);
      await tester.tap(find.text('Escuchar'));
      await tester.pumpAndSettle();
      expect(speaker.spoken, ['house']);
    });

    testWidgets('la ficha de una conjunción dice su registro', (tester) async {
      repo.words = [
        const VocabEntry(
          conceptId: 1,
          prompt: 'no sea que',
          answer: 'lest',
          cefr: 'C1',
          pos: 'conjunction',
          status: WordStatus.isNew,
          register: WordRegister.formal,
        ),
      ];
      await pump(tester);
      await open(tester);
      await tester.tap(find.text('no sea que'));
      await tester.pumpAndSettle();
      expect(find.text('Registro: formal'), findsOneWidget);
    });

    testWidgets('«Cargar más» pide el siguiente bloque', (tester) async {
      repo.words = [for (var i = 1; i <= 40; i++) word(i)];
      await pump(tester);
      await open(tester);
      final list = find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Cargar más'),
        300,
        scrollable: list,
      );
      await tester.tap(find.text('Cargar más'));
      await tester.pumpAndSettle();
      expect(repo.searches.last, '@30');
      await tester.scrollUntilVisible(
        find.text('palabra 40'),
        300,
        scrollable: list,
      );
      expect(find.text('Cargar más'), findsNothing);
    });
  });
}
