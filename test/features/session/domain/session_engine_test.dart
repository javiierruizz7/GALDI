// Los pasos de una sesión se leen mejor uno por línea.
// ignore_for_file: cascade_invocations

import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/flashcards/domain/answer_matcher.dart';
import 'package:galdi/features/flashcards/domain/card_progress.dart';
import 'package:galdi/features/flashcards/domain/fsrs_scheduler.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:galdi/features/session/domain/session_engine.dart';

import '../../../helpers/fakes.dart';

final now = DateTime.utc(2026, 12, 10, 9);

void main() {
  late FakeSessionRepository repo;

  setUp(() => repo = FakeSessionRepository());

  SessionEngine engine(List<int> ids, {AnswerMode mode = AnswerMode.text}) =>
      SessionEngine(
        cards: [
          for (final id in ids)
            card(id, accepted: id == 1 ? ['apple'] : ['word$id']),
        ],
        states: const {},
        repo: repo,
        sessionId: 'sesion-1',
        mode: mode,
        scheduler: FsrsScheduler(enableFuzzing: false),
        now: () => now,
      );

  test('acierto exacto → good y reps 1; errata → hard', () async {
    final e = engine([1, 2]);
    final f = e.submitText('Apple');
    expect(f, isA<Correct>());
    expect((f as Correct).match, MatchKind.exact);
    await e.next();
    expect(e.submitText('wordd2'), isA<Correct>());
    await e.next();
    expect(repo.records.map((r) => r.rating), [
      ReviewRating.good,
      ReviewRating.hard,
    ]);
    expect(repo.records.first.next.reps, 1);
    expect(repo.records.first.correct, isTrue);
    expect(repo.records.first.answer, 'Apple');
    expect(repo.records.first.mode, AnswerMode.text);
    expect(e.isFinished, isTrue);
    expect(e.summary.firstTryCorrect, 2);
  });

  test('fallo y acierto en el reintento → un solo record (again)', () async {
    final e = engine([1, 2]);
    expect(e.submitText('pear'), isA<Wrong>());
    await e.next();
    expect(e.current!.conceptId, 2);
    e.submitText('word2');
    await e.next();
    expect(e.current!.conceptId, 1);
    expect(e.attempt, 2);
    e.submitText('apple');
    await e.next();
    expect(repo.records.length, 2);
    expect(
      repo.records.where((r) => r.conceptId == 1).single.rating,
      ReviewRating.again,
    );
    expect(e.summary.recovered, 1);
    expect(e.summary.stamped.map((c) => c.conceptId), containsAll([1, 2]));
  });

  test('doble fallo → un record y queda en falladas', () async {
    final e = engine([1]);
    e.submitText('pear');
    await e.next();
    e.submitText('pear');
    await e.next();
    expect(repo.records.length, 1);
    expect(e.isFinished, isTrue);
    expect(e.summary.failed, 1);
    expect(e.summary.failedCards.single.conceptId, 1);
    expect(e.summary.stamped, isEmpty);
  });

  test(
    'fallo en voz + «Me ha entendido mal» → good y no se reencola',
    () async {
      final e = engine([1, 2], mode: AnswerMode.voice);
      final f = e.submitSpoken(['April', 'a pull']);
      expect(f, isA<Wrong>());
      expect((f as Wrong).heard, 'April');
      e.overrideCorrect();
      await e.next();
      final r = repo.records.single;
      expect(r.rating, ReviewRating.good);
      expect(r.correct, isTrue);
      expect(r.mode, AnswerMode.voice);
      e.submitText('word2');
      await e.next();
      expect(e.isFinished, isTrue);
      expect(e.summary.firstTryCorrect, 2);
    },
  );

  test('«Me ha entendido mal» solo vale tras un fallo en voz', () {
    final e = engine([1]);
    e.submitText('pear');
    expect(e.overrideCorrect, throwsStateError);
  });

  test(
    'sin oír nada → NothingHeard, sin record y sin gastar intento',
    () async {
      final e = engine([1], mode: AnswerMode.voice);
      expect(e.submitSpoken([]), isA<NothingHeard>());
      expect(e.submitSpoken(['', '  ']), isA<NothingHeard>());
      expect(e.attempt, 1);
      expect(e.submitSpoken(['apple']), isA<Correct>());
      await e.next();
      expect(repo.records.single.rating, ReviewRating.good);
    },
  );

  test('«No lo sé» → again y reencolada', () async {
    final e = engine([1, 2]);
    expect(e.dontKnow(), isA<Wrong>());
    await e.next();
    expect(repo.records.single.rating, ReviewRating.again);
    expect(repo.records.single.correct, isFalse);
    e.submitText('word2');
    await e.next();
    expect(e.current!.conceptId, 1);
  });

  test('cada record ocurre en su next(), antes de terminar', () async {
    final e = engine([1, 2, 3]);
    e.submitText('apple');
    expect(repo.records, isEmpty);
    await e.next();
    expect(repo.records.length, 1);
    expect(e.isFinished, isFalse);
  });

  test('el sessionId viaja en cada record y el id es un uuid', () async {
    final e = engine([1, 2]);
    e.submitText('apple');
    await e.next();
    e.submitText('x');
    await e.next();
    expect(repo.records.map((r) => r.sessionId).toSet(), {'sesion-1'});
    expect(
      repo.records.first.reviewId,
      matches(RegExp('^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-')),
    );
    expect(repo.records.first.reviewId, isNot(repo.records.last.reviewId));
  });

  test('un fallo de red se reintenta una vez; dos fallos → error', () async {
    final e = engine([1, 2]);
    repo.failRecords = 1;
    e.submitText('apple');
    await e.next();
    expect(repo.records.length, 1);
    repo.failRecords = 2;
    e.submitText('word2');
    await expectLater(e.next(), throwsA(isA<SessionNetworkError>()));
    expect(e.current!.conceptId, 2, reason: 'no avanza si no se guarda');
    await e.next();
    expect(repo.records.length, 2);
    expect(e.isFinished, isTrue);
  });

  test('responder dos veces la misma tarjeta es un error', () {
    final e = engine([1]);
    e.submitText('apple');
    expect(() => e.submitText('apple'), throwsStateError);
  });

  test('sin tarjetas → terminada desde el principio', () {
    final e = engine([]);
    expect(e.isFinished, isTrue);
    expect(e.current, isNull);
    expect(e.summary.cards, 0);
  });

  test('conceptos repetidos → una sola tarjeta', () {
    final e = SessionEngine(
      cards: [
        card(1),
        card(2),
        card(1, prompt: 'otra'),
      ],
      states: const {},
      repo: repo,
      sessionId: 's',
      mode: AnswerMode.text,
    );
    expect(e.total, 2);
    expect(e.current!.prompt, 'palabra');
  });

  group('puntuación', () {
    SessionEngine scored(
      List<int> ids, {
      String kind = 'due',
      Map<int, CardProgress> states = const {},
      AnswerMode mode = AnswerMode.text,
    }) => SessionEngine(
      cards: [for (final id in ids) card(id, kind: kind)],
      states: states,
      repo: repo,
      sessionId: 'sesion-1',
      mode: mode,
      scheduler: FsrsScheduler(enableFuzzing: false),
      now: () => now,
    );

    test('exacto + errata + fallo y recuperada', () async {
      final e = scored([1, 2, 3]);
      e.submitText('word1');
      await e.next();
      expect(e.lastXp, 10);
      e.submitText('wordd2');
      await e.next();
      expect(e.lastXp, 5);
      e.submitText('nope');
      await e.next();
      expect(e.lastXp, 2);
      expect(e.combo, 0);
      e.submitText('word3');
      await e.next();
      expect(e.xp, 10 + 5 + 2 + 5);
      expect(e.summary.xp, 22);
      expect(e.summary.bestCombo, 2);
    });

    test('combo tras 6 aciertos y palabra nueva', () async {
      final e = scored([1, 2, 3, 4, 5, 6], kind: 'new');
      for (var i = 1; i <= 6; i++) {
        e.submitText('word$i');
        await e.next();
      }
      expect(e.combo, 6);
      expect(e.summary.bestCombo, 6);
      // 4 × (10 + 5) + 2 × (20 + 5)
      expect(e.xp, 110);
    });

    test('«Me ha entendido mal» puntúa como acierto exacto', () async {
      final e = scored([1], mode: AnswerMode.voice);
      e.submitSpoken(['nope']);
      e.overrideCorrect();
      await e.next();
      expect(e.xp, 10);
      expect(e.summary.mode, AnswerMode.voice);
    });

    test('sin oír nada no puntúa; sin voz el modo es texto', () async {
      final e = scored([1], mode: AnswerMode.voice);
      e.submitSpoken([]);
      expect(e.xp, 0);
      expect(e.lastXp, isNull);
      e.submitText('word1');
      await e.next();
      expect(e.summary.mode, AnswerMode.text);
    });

    test('sello de oro solo si pasa a dominada en esta sesión', () async {
      CardProgress review(int id, double stability) => CardProgress(
        conceptId: id,
        due: now,
        phase: CardPhase.review,
        reps: 6,
        lapses: 0,
        stability: stability,
        difficulty: 5,
        lastReview: now.subtract(Duration(days: stability.round())),
      );
      final e = scored([1, 2], states: {1: review(1, 15), 2: review(2, 30)});
      e.submitText('word1');
      await e.next();
      e.submitText('word2');
      await e.next();
      expect(repo.records.first.next.stability, greaterThanOrEqualTo(21));
      expect(e.summary.goldStamps.map((c) => c.conceptId), [1]);
    });
  });
}
