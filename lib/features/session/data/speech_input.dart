/// Reconocimiento de voz (una frase cada vez) con `speech_to_text`.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

sealed class SpeechResult {
  const new();
}

/// Se reconoció algo: todas las alternativas, la más probable primero.
class SpeechHeard extends SpeechResult {
  const new(this.alternatives);

  final List<String> alternatives;
}

/// No se oyó nada: se repite sin penalizar.
class SpeechSilence extends SpeechResult {
  const new();
}

/// El navegador no permite reconocer voz o se denegó el micrófono.
class SpeechUnavailable extends SpeechResult {
  const new();
}

abstract interface class SpeechInput {
  Future<bool> get available;
  Future<SpeechResult> listenOnce({
    String localeId = 'en-US',
    Duration timeout = const Duration(seconds: 6),
  });
  Future<void> stop();
}

final speechInputProvider = Provider<SpeechInput>((ref) => DeviceSpeechInput());

class DeviceSpeechInput implements SpeechInput {
  final _stt = SpeechToText();
  Future<bool>? _init;
  Completer<SpeechResult>? _pending;

  void _complete(SpeechResult r) {
    final p = _pending;
    if (p != null && !p.isCompleted) p.complete(r);
  }

  @override
  Future<bool> get available => _init ??= _initialize();

  Future<bool> _initialize() async {
    try {
      return await _stt.initialize(
        onError: (e) => _complete(
          e.errorMsg.contains('permission') || e.errorMsg.contains('allowed')
              ? const SpeechUnavailable()
              : const SpeechSilence(),
        ),
        onStatus: (status) {
          if (status == SpeechToText.doneStatus ||
              status == SpeechToText.notListeningStatus) {
            // Si terminó sin resultado final, no se oyó nada.
            Future<void>.delayed(
              const Duration(milliseconds: 400),
              () => _complete(const SpeechSilence()),
            );
          }
        },
      );
    } on Exception {
      return false;
    }
  }

  @override
  Future<SpeechResult> listenOnce({
    String localeId = 'en-US',
    Duration timeout = const Duration(seconds: 6),
  }) async {
    if (!await available) return const SpeechUnavailable();
    final pending = _pending = Completer<SpeechResult>();
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        partialResults: false,
        cancelOnError: true,
        listenFor: timeout,
        pauseFor: const Duration(seconds: 3),
      ),
      onResult: (r) {
        if (!r.finalResult) return;
        final words = [
          for (final a in r.alternates)
            if (a.recognizedWords.trim().isNotEmpty) a.recognizedWords,
        ];
        _complete(words.isEmpty ? const SpeechSilence() : SpeechHeard(words));
      },
    );
    return await pending.future.timeout(
      timeout + const Duration(seconds: 3),
      onTimeout: () {
        unawaited(_stt.stop());
        return const SpeechSilence();
      },
    );
  }

  @override
  Future<void> stop() => _stt.stop();
}
