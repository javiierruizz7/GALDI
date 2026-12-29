/// Pronunciación de la palabra con la síntesis de voz del dispositivo.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

abstract interface class Speaker {
  Future<void> speak(String text, {String lang = 'en-US'});
}

final speakerProvider = Provider<Speaker>((ref) => DeviceSpeaker());

class DeviceSpeaker implements Speaker {
  final _tts = FlutterTts();

  @override
  Future<void> speak(String text, {String lang = 'en-US'}) async {
    try {
      await _tts.stop();
      await _tts.setLanguage(lang);
      await _tts.speak(text);
    } on Exception {
      // Sin voz disponible: la palabra sigue escrita en pantalla.
    }
  }
}
