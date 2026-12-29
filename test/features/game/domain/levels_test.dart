import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/game/domain/levels.dart';

void main() {
  test('XP para cada nivel', () {
    expect(xpForLevel(1), 0);
    expect(xpForLevel(2), 100);
    expect(xpForLevel(3), 332);
    expect(xpForLevel(5), 1100);
    expect(xpForLevel(10), 4475);
  });

  test('nivel según el XP', () {
    expect(levelForXp(0), 1);
    expect(levelForXp(99), 1);
    expect(levelForXp(100), 2);
    expect(levelForXp(4475), 10);
    expect(levelForXp(1 << 30), 99);
  });

  test('progreso dentro del nivel', () {
    expect(levelProgress(150), (level: 2, into: 50, needed: 232));
    expect(levelProgress(0), (level: 1, into: 0, needed: 100));
  });
}
