/// Sonidos de juego: acierto, fallo y subida de nivel. Silenciables en
/// Perfil; nunca bloquean ni rompen la sesión.
library;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/core/prefs.dart';

enum GameSound {
  correct('sounds/correct.wav'),
  wrong('sounds/wrong.wav'),
  levelUp('sounds/level_up.wav');

  new(this.asset);

  /// Ruta dentro de `assets/`.
  final String asset;
}

abstract interface class SoundPlayer {
  Future<void> play(String asset);
}

/// Reproductor real (un `AudioPlayer` por sonido, en modo baja latencia).
class DeviceSoundPlayer implements SoundPlayer {
  final _players = <String, AudioPlayer>{};

  @override
  Future<void> play(String asset) async {
    var p = _players[asset];
    if (p == null) {
      p = _players[asset] = AudioPlayer();
      await p.setPlayerMode(PlayerMode.lowLatency);
    }
    await p.stop();
    await p.play(AssetSource(asset));
  }
}

class GameSounds {
  new(this._player, this._prefs);

  final SoundPlayer _player;
  final Prefs _prefs;

  Future<void> play(GameSound sound) async {
    if (!_prefs.soundOn) return;
    try {
      await _player.play(sound.asset);
    } on Object catch (e) {
      // Autoplay bloqueado, sin altavoz…: el juego sigue sin sonido.
      debugPrint('sonido ${sound.name} no disponible: $e');
    }
  }
}

final soundPlayerProvider = Provider<SoundPlayer>((ref) => DeviceSoundPlayer());

final gameSoundsProvider = Provider<GameSounds>(
  (ref) => GameSounds(ref.watch(soundPlayerProvider), ref.watch(prefsProvider)),
);
