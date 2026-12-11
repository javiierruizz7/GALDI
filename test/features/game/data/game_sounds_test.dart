import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/features/game/data/game_sounds.dart';

import '../../../helpers/fakes.dart';

class _Player implements SoundPlayer {
  final played = <String>[];
  bool fail = false;

  @override
  Future<void> play(String asset) async {
    if (fail) throw Exception('autoplay bloqueado');
    played.add(asset);
  }
}

void main() {
  test('suena el fichero de cada sonido', () async {
    final player = _Player();
    final sounds = GameSounds(player, await fakePrefs());
    await sounds.play(GameSound.correct);
    await sounds.play(GameSound.wrong);
    await sounds.play(GameSound.levelUp);
    expect(player.played, [
      'sounds/correct.wav',
      'sounds/wrong.wav',
      'sounds/level_up.wav',
    ]);
  });

  test('activados por defecto; silenciados no suenan', () async {
    final prefs = await fakePrefs();
    expect(prefs.soundOn, isTrue);
    await prefs.setSoundOn(on: false);
    final player = _Player();
    await GameSounds(player, prefs).play(GameSound.correct);
    expect(player.played, isEmpty);
  });

  test('si el navegador bloquea el audio no pasa nada', () async {
    final player = _Player()..fail = true;
    await expectLater(
      GameSounds(player, await fakePrefs()).play(GameSound.correct),
      completes,
    );
  });
}
