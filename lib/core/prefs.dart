/// Preferencias locales del dispositivo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:galdi/features/flashcards/domain/grading.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Prefs {
  new(this._sp);

  final SharedPreferences _sp;

  /// Nº de tarjetas del último «Practicar» (por defecto 20).
  int get lastCount => _sp.getInt('last_count') ?? 20;
  Future<void> setLastCount(int v) => _sp.setInt('last_count', v);

  /// Modo de la última sesión (por defecto voz).
  AnswerMode get lastMode =>
      _sp.getString('last_mode') == 'text' ? AnswerMode.text : AnswerMode.voice;
  Future<void> setLastMode(AnswerMode m) => _sp.setString('last_mode', m.name);

  /// Sonidos de juego (activados por defecto).
  bool get soundOn => _sp.getBool('sound_on') ?? true;
  Future<void> setSoundOn({required bool on}) => _sp.setBool('sound_on', on);

  ThemeMode get themeMode => switch (_sp.getString('theme_mode')) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  Future<void> setThemeMode(ThemeMode m) => _sp.setString('theme_mode', m.name);
}

/// Se sobreescribe en `main` (y en los tests) con la instancia real.
final prefsProvider = Provider<Prefs>(
  (ref) => throw UnimplementedError('prefsProvider sin inicializar'),
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.read(prefsProvider).themeMode;

  Future<void> set(ThemeMode mode) async {
    state = mode;
    await ref.read(prefsProvider).setThemeMode(mode);
  }
}

/// Sonidos de juego activados (interruptor de Perfil).
class SoundOnNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(prefsProvider).soundOn;

  Future<void> set({required bool on}) async {
    state = on;
    await ref.read(prefsProvider).setSoundOn(on: on);
  }
}

final soundOnProvider = NotifierProvider<SoundOnNotifier, bool>(
  SoundOnNotifier.new,
);

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
