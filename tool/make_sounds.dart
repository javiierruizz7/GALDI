// Genera los sonidos de juego (WAV, 16 bit, mono, 22 050 Hz) a partir de
// senos cortos, sin recursos de terceros: `dart run tool/make_sounds.dart`.
// Es un script de línea de órdenes: escribir por consola es lo esperado.
// ignore_for_file: avoid_print

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const _rate = 22050;

/// Una nota: frecuencia en Hz (0 = silencio) y duración en segundos.
typedef Note = (double hz, double seconds);

Uint8List _wav(List<Note> notes, {double volume = 0.35}) {
  final samples = <int>[];
  for (final (hz, seconds) in notes) {
    final n = (seconds * _rate).round();
    for (var i = 0; i < n; i++) {
      // Envolvente: subida de 5 ms y caída exponencial suave.
      final t = i / _rate;
      final attack = math.min(1, t / 0.005);
      final decay = math.exp(-3 * t / seconds);
      final v = hz == 0
          ? 0.0
          : math.sin(2 * math.pi * hz * t) * attack * decay * volume;
      samples.add((v * 32767).round());
    }
  }
  final data = ByteData(44 + samples.length * 2);
  void str(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, _rate, Endian.little)
    ..setUint32(28, _rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, samples[i], Endian.little);
  }
  return data.buffer.asUint8List();
}

void main() {
  final sounds = <String, List<Note>>{
    // Dos notas ascendentes (mi–la).
    'correct': [(659.3, 0.09), (880, 0.16)],
    // Dos notas graves descendentes.
    'wrong': [(311.1, 0.12), (233.1, 0.2)],
    // Arpegio do–mi–sol–do.
    'level_up': [(523.3, 0.1), (659.3, 0.1), (784, 0.1), (1046.5, 0.3)],
  };
  for (final MapEntry(:key, :value) in sounds.entries) {
    final file = File('assets/sounds/$key.wav')..writeAsBytesSync(_wav(value));
    print('${file.path}: ${file.lengthSync()} bytes');
  }
}
