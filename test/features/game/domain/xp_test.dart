import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/game/domain/xp.dart';

void main() {
  int one(AnswerResult r, {int attempt = 1, bool isNew = false}) =>
      SessionScore().add(result: r, attempt: attempt, isNew: isNew);

  test('XP base por respuesta', () {
    expect(one(AnswerResult.exact), 10);
    expect(one(AnswerResult.typo), 5);
    expect(one(AnswerResult.exact, attempt: 2), 5);
    expect(one(AnswerResult.wrong), 2);
    expect(one(AnswerResult.exact, isNew: true), 15);
    expect(one(AnswerResult.wrong, isNew: true), 7);
  });

  test('combo ×2 desde 5 y ×3 desde 10; un fallo lo rompe', () {
    final s = SessionScore();
    final gained = [
      for (var i = 0; i < 5; i++)
        s.add(result: AnswerResult.exact, attempt: 1, isNew: false),
    ];
    expect(gained, [10, 10, 10, 10, 20]);
    expect(s.xp, 60);
    expect(s.combo, 5);
    for (var i = 0; i < 4; i++) {
      s.add(result: AnswerResult.exact, attempt: 1, isNew: false);
    }
    expect(s.add(result: AnswerResult.exact, attempt: 1, isNew: false), 30);
    expect(s.combo, 10);
    s.add(result: AnswerResult.wrong, attempt: 1, isNew: false);
    expect(s.combo, 0);
    expect(s.bestCombo, 10);
  });

  test('el +5 de palabra nueva no se multiplica', () {
    final s = SessionScore();
    for (var i = 0; i < 4; i++) {
      s.add(result: AnswerResult.exact, attempt: 1, isNew: true);
    }
    expect(s.add(result: AnswerResult.exact, attempt: 1, isNew: true), 25);
  });
}
