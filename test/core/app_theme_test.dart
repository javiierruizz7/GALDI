import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:galdi/core/theme/app_theme.dart';
import 'package:galdi/core/theme/palette.dart';

void main() {
  test('tema claro: océano y sol', () {
    final t = buildTheme(Brightness.light);
    expect(t.colorScheme.primary, Palette.ocean);
    expect(t.colorScheme.secondary, Palette.sun);
    expect(t.scaffoldBackgroundColor, Palette.background);
  });

  test('tema oscuro: fondo #0A1F33 y mismos acentos', () {
    final t = buildTheme(Brightness.dark);
    expect(t.brightness, Brightness.dark);
    expect(t.scaffoldBackgroundColor, const Color(0xFF0A1F33));
    expect(t.colorScheme.secondary, Palette.sun);
  });
}
