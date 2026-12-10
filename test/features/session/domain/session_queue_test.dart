import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/session/domain/session_queue.dart';

/// Recorre la cola respondiendo según [correct] (id, intento) y devuelve el
/// orden en que aparecieron las tarjetas.
List<int> run(SessionQueue q, bool Function(int id, int attempt) correct) {
  final seen = <int>[];
  while (!q.isFinished) {
    final id = q.current!;
    seen.add(id);
    q.answer(correct: correct(id, q.attempt));
  }
  return seen;
}

void main() {
  group('SessionQueue', () {
    test('la fallada vuelve tras 3 tarjetas', () {
      final q = SessionQueue([1, 2, 3, 4, 5]);
      final seen = run(q, (id, attempt) => !(id == 1 && attempt == 1));
      expect(seen, [1, 2, 3, 4, 1, 5]);
      expect(q.outcomes[1], CardOutcome.recovered);
      expect(q.outcomes[2], CardOutcome.firstTry);
    });

    test('si quedan menos de 3, vuelve al final', () {
      final q = SessionQueue([1, 2]);
      expect(run(q, (id, attempt) => !(id == 1 && attempt == 1)), [1, 2, 1]);
    });

    test('una sola tarjeta fallada dos veces: fallada, sin más reintentos', () {
      final q = SessionQueue([1]);
      expect(run(q, (_, _) => false), [1, 1]);
      expect(q.isFinished, isTrue);
      expect(q.outcomes[1], CardOutcome.failed);
    });

    test('como máximo un reintento por palabra', () {
      final q = SessionQueue([1, 2, 3, 4, 5]);
      final seen = run(q, (id, _) => id != 1);
      expect(seen.where((id) => id == 1).length, 2);
      expect(q.outcomes[1], CardOutcome.failed);
    });

    test('attempt es 2 solo en la reaparición', () {
      final q = SessionQueue([1, 2]);
      expect(q.attempt, 1);
      q.answer(correct: false); // 1 falla
      expect(q.current, 2);
      expect(q.attempt, 1);
      q.answer(correct: true);
      expect(q.current, 1);
      expect(q.attempt, 2);
    });

    test(
      'settled sube al acertar o al segundo fallo, no al primero; total fijo',
      () {
        final q = SessionQueue([1, 2]);
        expect(q.total, 2);
        q.answer(correct: false);
        expect(q.settled, 0);
        q.answer(correct: true);
        expect(q.settled, 1);
        q.answer(correct: false);
        expect(q.settled, 2);
        expect(q.total, 2);
      },
    );

    test('lista vacía: terminada y sin tarjeta', () {
      final q = SessionQueue([]);
      expect(q.isFinished, isTrue);
      expect(q.current, isNull);
      expect(() => q.answer(correct: true), throwsStateError);
    });

    test('ids repetidos -> ArgumentError', () {
      expect(() => SessionQueue([1, 1]), throwsArgumentError);
    });
  });
}
